package com.mudoo.player

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.net.URL

class GemmaDownloadProtocolTest {

    @Test
    fun acceptsHttpsWithoutEmbeddedCredentials() {
        val url = GemmaDownloadProtocol.validateHttpsUrl(URL("https://models.example.com/gemma.task"))
        assertEquals("https", url.protocol)
        assertEquals("models.example.com", url.host)
    }

    @Test
    fun rejectsHttpAndCredentialBearingUrls() {
        assertRejected { GemmaDownloadProtocol.validateHttpsUrl(URL("http://models.example.com/gemma.task")) }
        assertRejected { GemmaDownloadProtocol.validateHttpsUrl(URL("https://user:password@models.example.com/gemma.task")) }
    }

    @Test
    fun redirectResolutionRejectsHttpsDowngrade() {
        val base = URL("https://models.example.com/models/gemma.task")
        val resolved = GemmaDownloadProtocol.resolveRedirect(base, "../cdn/gemma.task")
        assertEquals("https", resolved.protocol)
        assertEquals("/cdn/gemma.task", resolved.path)

        assertRejected {
            GemmaDownloadProtocol.resolveRedirect(base, "http://cdn.example.com/gemma.task")
        }
        assertRejected { GemmaDownloadProtocol.resolveRedirect(base, "") }
    }

    @Test
    fun recognizesOnlySupportedRedirectStatuses() {
        listOf(301, 302, 303, 307, 308).forEach {
            assertTrue("Expected redirect status $it", GemmaDownloadProtocol.isRedirectCode(it))
        }
        listOf(200, 206, 304, 400, 416, 500).forEach {
            assertFalse("Unexpected redirect status $it", GemmaDownloadProtocol.isRedirectCode(it))
        }
    }

    @Test
    fun parsesContentRangeStartAndTotal() {
        val range = "bytes 1024-2047/4096"
        assertEquals(1024L, GemmaDownloadProtocol.parseContentRangeStart(range))
        assertEquals(4096L, GemmaDownloadProtocol.parseContentRangeTotal(range))

        assertEquals(0L, GemmaDownloadProtocol.parseContentRangeStart("bytes 0-99/100"))
        assertNull(GemmaDownloadProtocol.parseContentRangeStart("bytes 99-100/100"))
        assertNull(GemmaDownloadProtocol.parseContentRangeTotal("bytes 0-99/*"))
        assertNull(GemmaDownloadProtocol.parseContentRangeTotal(null))
    }

    @Test
    fun validatesSha256ShapeWithoutInventingModelHashes() {
        assertTrue(GemmaDownloadProtocol.isValidSha256("a".repeat(64)))
        assertTrue(GemmaDownloadProtocol.isValidSha256("ABCDEF0123456789".repeat(4)))
        assertFalse(GemmaDownloadProtocol.isValidSha256(""))
        assertFalse(GemmaDownloadProtocol.isValidSha256("a".repeat(63)))
        assertFalse(GemmaDownloadProtocol.isValidSha256("g".repeat(64)))
    }

    private fun assertRejected(block: () -> Unit) {
        var rejected = false
        try {
            block()
        } catch (_: IllegalArgumentException) {
            rejected = true
        }
        assertTrue("Expected validation to reject the supplied value", rejected)
    }
}
