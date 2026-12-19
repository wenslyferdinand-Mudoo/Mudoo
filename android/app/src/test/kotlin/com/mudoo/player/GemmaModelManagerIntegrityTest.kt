package com.mudoo.player

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.security.MessageDigest

/** Pure-JVM tests for the Gemma model integrity helpers. */
class GemmaModelManagerIntegrityTest {

    @get:Rule
    val tmp: TemporaryFolder = TemporaryFolder()

    private fun sha256Hex(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        digest.update(file.readBytes())
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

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

    // ── Promotion semantics ──────────────────────────────────

    @Test
    fun `promotion installs the new file when none existed`() {
        val dest = File(tmp.root, "model.task")
        val temp = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(5, 5)) }
        GemmaModelManager.promoteModelFile(temp, dest)
        assertArrayEquals(byteArrayOf(5, 5), dest.readBytes())
        assertFalse(temp.exists())
        assertFalse(File(tmp.root, "model.task.bak").exists())
    }

    @Test
    fun `promotion replaces the previous model and removes the backup`() {
        val dest = File(tmp.root, "model.task").apply { writeBytes(byteArrayOf(1)) }
        val temp = File(tmp.root, "model.task.part").apply { writeBytes(byteArrayOf(2, 2)) }
        GemmaModelManager.promoteModelFile(temp, dest)
        assertArrayEquals(byteArrayOf(2, 2), dest.readBytes())
        assertFalse(File(tmp.root, "model.task.bak").exists())
    }

    @Test
    fun `failed promotion restores the previous model`() {
        val dest = File(tmp.root, "model.task").apply { writeBytes(byteArrayOf(7)) }
        val missingTemp = File(tmp.root, "does-not-exist.part")
        try {
            GemmaModelManager.promoteModelFile(missingTemp, dest)
            throw AssertionError("promotion should have failed")
        } catch (expected: java.io.IOException) {
            // expected
        }
        assertArrayEquals(byteArrayOf(7), dest.readBytes())
    }
}
