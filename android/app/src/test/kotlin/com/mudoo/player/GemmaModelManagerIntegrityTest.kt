package com.mudoo.player

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.security.MessageDigest

/** Pure-JVM tests for the Gemma model integrity helpers. */
class GemmaModelManagerIntegrityTest {

    @get:Rule
    val tmp: TemporaryFolder = TemporaryFolder()

    private class RenameFailingFile(path: String) : File(path) {
        override fun renameTo(dest: File): Boolean = false
    }

    private fun sha256Hex(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        digest.update(file.readBytes())
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    private fun sha256Hex(bytes: ByteArray): String =
        MessageDigest.getInstance("SHA-256")
            .digest(bytes)
            .joinToString("") { "%02x".format(it) }

    // ── Fingerprint validation ───────────────────────────────

    @Test
    fun `blank expected fingerprint is never accepted`() {
        val file = tmp.newFile("model.task").apply { writeBytes(byteArrayOf(1, 2, 3)) }
        assertFalse(GemmaModelManager.verifyFileChecksum(file, ""))
        assertFalse(GemmaModelManager.verifyFileChecksum(file, "   "))
    }

    @Test
    fun `malformed fingerprint is rejected`() {
        val file = tmp.newFile("model.task").apply { writeBytes(byteArrayOf(1, 2, 3)) }
        assertFalse(GemmaModelManager.verifyFileChecksum(file, "abc123"))
        assertFalse(GemmaModelManager.verifyFileChecksum(file, "z".repeat(64)))
        assertFalse(GemmaModelManager.verifyFileChecksum(file, "a".repeat(63)))
    }

    @Test
    fun `missing file is rejected`() {
        val missing = File(tmp.root, "absent.task")
        assertFalse(GemmaModelManager.verifyFileChecksum(missing, "a".repeat(64)))
    }

    @Test
    fun `correct fingerprint is accepted`() {
        val content = byteArrayOf(9, 8, 7, 6)
        val file = tmp.newFile("model.task").apply { writeBytes(content) }
        assertTrue(GemmaModelManager.verifyFileChecksum(file, sha256Hex(file)))
        // uppercase hex must also match
        assertTrue(GemmaModelManager.verifyFileChecksum(file, sha256Hex(file).uppercase()))
    }

    @Test
    fun `corrupted file fails verification`() {
        val file = tmp.newFile("model.task").apply { writeBytes(byteArrayOf(1, 2, 3)) }
        val expected = sha256Hex(file)
        file.writeBytes(byteArrayOf(9, 9, 9))
        assertFalse(GemmaModelManager.verifyFileChecksum(file, expected))
    }

    @Test
    fun `unhashable file is rejected instead of throwing`() {
        // A directory exists and is readable but cannot be hashed.
        val dir = tmp.newFolder("not-a-file.task")
        assertFalse(GemmaModelManager.verifyFileChecksum(dir, "a".repeat(64)))
    }

    // ── Load gate ────────────────────────────────────────────

    @Test
    fun `loadable gate passes only for a verified readable model`() {
        val model = tmp.newFile("model.task").apply { writeBytes(byteArrayOf(4, 2)) }
        assertTrue(GemmaModelManager.isModelFileLoadable(model, sha256Hex(model)))

        model.writeBytes(byteArrayOf(0))
        assertFalse(GemmaModelManager.isModelFileLoadable(model, "a".repeat(64)))
        assertFalse(
            GemmaModelManager.isModelFileLoadable(File(tmp.root, "gone.task"), "a".repeat(64)),
        )
        assertFalse(GemmaModelManager.isModelFileLoadable(model, ""))
    }

    // ── Promotion semantics ──────────────────────────────────

    @Test
    fun `promotion installs the new file when none existed`() {
        val dest = File(tmp.root, "model.task")
        val temp = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(5, 5)) }
        GemmaModelManager.promoteModelFile(temp, dest, sha256Hex(temp))
        assertArrayEquals(byteArrayOf(5, 5), dest.readBytes())
        assertFalse(temp.exists())
        assertFalse(File(tmp.root, "model.task.bak").exists())
    }

    @Test
    fun `promotion replaces the previous model and removes the backup`() {
        val dest = File(tmp.root, "model.task").apply { writeBytes(byteArrayOf(1)) }
        val temp = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(2, 2)) }
        GemmaModelManager.promoteModelFile(temp, dest, sha256Hex(temp))
        assertArrayEquals(byteArrayOf(2, 2), dest.readBytes())
        assertFalse(File(tmp.root, "model.task.bak").exists())
    }

    @Test
    fun `promotion refuses an unverified payload and keeps the previous model`() {
        val dest = File(tmp.root, "model.task").apply { writeBytes(byteArrayOf(7)) }
        val temp = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(9, 9)) }
        try {
            GemmaModelManager.promoteModelFile(temp, dest, sha256Hex(byteArrayOf(1, 2, 3)))
            fail("promotion should have been refused")
        } catch (expected: SecurityException) {
            // expected
        }
        assertArrayEquals(byteArrayOf(7), dest.readBytes())
        assertFalse(File(tmp.root, "model.task.bak").exists())
        assertTrue(temp.exists()) // caller decides whether to keep it for resume
    }

    @Test
    fun `promotion refuses when no fingerprint is configured`() {
        val dest = File(tmp.root, "model.task").apply { writeBytes(byteArrayOf(3)) }
        val temp = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(3)) }
        try {
            GemmaModelManager.promoteModelFile(temp, dest, "")
            fail("promotion should have been refused")
        } catch (expected: SecurityException) {
            // expected
        }
        assertArrayEquals(byteArrayOf(3), dest.readBytes())
    }

    @Test
    fun `failed install rename restores the previous model from backup`() {
        val dest = File(tmp.root, "model.task").apply { writeBytes(byteArrayOf(7)) }
        val tempFile = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(4, 4)) }
        val temp = RenameFailingFile(tempFile.path)

        try {
            GemmaModelManager.promoteModelFile(temp, dest, sha256Hex(tempFile))
            fail("promotion should have failed after preserving the previous model")
        } catch (expected: java.io.IOException) {
            // The install rename fails after the old model has moved to .bak.
        }

        assertArrayEquals(byteArrayOf(7), dest.readBytes())
        assertFalse(File(tmp.root, "model.task.bak").exists())
        assertArrayEquals(byteArrayOf(4, 4), tempFile.readBytes())
    }

    @Test
    fun `promotion preserves an existing backup when the live model is unverified`() {
        val dest = File(tmp.root, "model.task").apply { writeBytes(byteArrayOf(1)) }
        val backup = File(tmp.root, "model.task.bak").apply { writeBytes(byteArrayOf(8, 8)) }
        val temp = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(2, 2)) }

        try {
            GemmaModelManager.promoteModelFile(temp, dest, sha256Hex(temp))
            fail("promotion must not overwrite an unverified backup")
        } catch (expected: java.io.IOException) {
            // Existing backup is preserved until the live file is verified.
        }

        assertArrayEquals(byteArrayOf(1), dest.readBytes())
        assertArrayEquals(byteArrayOf(8, 8), backup.readBytes())
        assertArrayEquals(byteArrayOf(2, 2), temp.readBytes())
    }

    @Test
    fun `promotion recovers a missing destination before installing the new model`() {
        val dest = File(tmp.root, "model.task")
        val backup = File(tmp.root, "model.task.bak").apply { writeBytes(byteArrayOf(1, 1)) }
        val temp = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(2, 2)) }

        GemmaModelManager.promoteModelFile(temp, dest, sha256Hex(temp))

        assertArrayEquals(byteArrayOf(2, 2), dest.readBytes())
        assertFalse(backup.exists())
        assertFalse(temp.exists())
    }

    @Test
    fun `delete preserves backup when the live model cannot be removed`() {
        val liveDirectory = tmp.newFolder("model.task")
        File(liveDirectory, "nested").writeText("keep")
        val backup = File(tmp.root, "model.task.bak").apply { writeBytes(byteArrayOf(8)) }
        val partial = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(9)) }

        assertFalse(GemmaModelManager.deleteModelFiles(tmp.root, "model.task"))
        assertTrue(liveDirectory.exists())
        assertTrue(backup.exists())
        assertTrue(partial.exists())
    }

    // ── Crash recovery ───────────────────────────────────────

    @Test
    fun `interrupted promotion restores the previous model from backup`() {
        // Simulates a crash between "backup created" and "new file installed":
        // .bak exists, live file is gone.
        File(tmp.root, "model.task.bak").apply { writeBytes(byteArrayOf(8, 8)) }
        GemmaModelManager.recoverInterruptedPromotion(tmp.root, "model.task")
        assertArrayEquals(
            byteArrayOf(8, 8),
            File(tmp.root, "model.task").readBytes(),
        )
        assertFalse(File(tmp.root, "model.task.bak").exists())
    }

    @Test
    fun `recovery keeps a live model and clears nothing`() {
        File(tmp.root, "model.task").apply { writeBytes(byteArrayOf(1)) }
        File(tmp.root, "model.task.bak").apply { writeBytes(byteArrayOf(2)) }
        GemmaModelManager.recoverInterruptedPromotion(tmp.root, "model.task")
        // Live file present: no restore attempted. The backup is retained
        // until a later promotion can verify the live file before retiring it.
        assertArrayEquals(byteArrayOf(1), File(tmp.root, "model.task").readBytes())
    }
}
