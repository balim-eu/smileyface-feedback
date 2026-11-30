package dev.smileyface.feedback

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color as ComposeColor
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.click
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.performTouchInput
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.sun.net.httpserver.HttpServer
import java.net.InetSocketAddress
import java.time.Instant
import java.util.concurrent.CopyOnWriteArrayList
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.GraphicsMode

private val report = FeedbackReport(
    message = "The total is wrong",
    appVersion = "1.4.0",
    buildNumber = "212",
    stage = "staging",
    osVersion = "15",
    locale = "en",
    route = "/orders/103",
    user = SmileyfaceFeedbackUser(id = "user-1", email = "tester@example.com"),
    sentAt = Instant.ofEpochSecond(1_764_504_000),
)

/** A server on this machine that answers [status] and keeps the bodies it was sent. */
private class Server(private val status: Int) : AutoCloseable {
    val bodies = CopyOnWriteArrayList<String>()
    private val server = HttpServer.create(InetSocketAddress("127.0.0.1", 0), 0).apply {
        createContext("/feedback") { exchange ->
            bodies += exchange.requestBody.readBytes().toString(Charsets.ISO_8859_1)
            exchange.sendResponseHeaders(status, -1)
            exchange.close()
        }
        start()
    }
    val url = "http://127.0.0.1:${server.address.port}/feedback?token=secret"

    override fun close() = server.stop(0)
}

@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class FeedbackTest {
    @get:Rule
    val compose = createComposeRule()

    @Before
    fun freshLaunch() {
        FeedbackStore.resetLaunch()
    }

    /** Shakes once the app is drawn, which a test does only when asked, so there is a screenshot. */
    private fun shake(shakes: MutableSharedFlow<Unit>) {
        compose.onRoot().captureToImage()
        shakes.tryEmit(Unit)
    }

    @Test
    fun theReportHasTheFieldsOfEveryPlatform() {
        assertEquals(
            listOf(
                "message", "appVersion", "buildNumber", "stage", "platform", "osVersion", "locale", "route", "userId",
                "email", "sentAt",
            ),
            report.fields.map { it.first },
        )
        assertEquals("android", report.fields.first { it.first == "platform" }.second)
        assertEquals("2025-11-30T12:00:00.000Z", report.fields.last().second)
        assertFalse(report.copy(user = null).fields.any { it.first == "userId" || it.first == "email" })
    }

    @Test
    fun theBodyIsAFormWithTheScreenshot() {
        val body = FeedbackSender.body(listOf("message" to "Hi"), byteArrayOf(0x89.toByte(), 0x50), "b")
            .toString(Charsets.ISO_8859_1)
        assertTrue(body.startsWith("--b\r\nContent-Disposition: form-data; name=\"message\"\r\n\r\nHi\r\n"))
        assertTrue(
            body.contains(
                "--b\r\nContent-Disposition: form-data; name=\"screenshot\"; filename=\"screenshot.png\"\r\n" +
                    "Content-Type: image/png\r\n\r\n",
            ),
        )
        assertTrue(body.endsWith("\r\n--b--\r\n"))
    }

    @Test
    fun postsTheFormToTheUrl() = runBlocking {
        Server(201).use { server ->
            assertTrue(FeedbackSender(server.url).send(report, "png".toByteArray()))
            val body = server.bodies.single()
            assertTrue(body.contains("name=\"message\"\r\n\r\nThe total is wrong\r\n"))
            assertTrue(body.contains("name=\"email\"\r\n\r\ntester@example.com\r\n"))
            assertTrue(body.contains("filename=\"screenshot.png\""))
        }
    }

    @Test
    fun anythingButA2xxIsNotSent() = runBlocking {
        Server(500).use { assertFalse(FeedbackSender(it.url).send(report, ByteArray(0))) }
        Server(302).use { assertFalse(FeedbackSender(it.url).send(report, ByteArray(0))) }
    }

    @Test
    fun withoutAUrlItIsNotSent() = runBlocking {
        assertFalse(FeedbackSender("").send(report, ByteArray(0)))
    }

    @Test
    fun theLinesGoOntoTheScreenshotFromTheTopLeft() {
        val screenshot = Bitmap.createBitmap(500, 1000, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
        val line = Stroke(Ink.Blue, listOf(Offset(0.1f, 0.1f), Offset(0.9f, 0.1f)))
        val png = render(screenshot, listOf(line))
        val image = BitmapFactory.decodeByteArray(png, 0, png.size)
        assertEquals(500, image.width)
        assertEquals(Color.rgb(0x3B, 0x82, 0xF6), image.getPixel(250, 100) or 0xFF000000.toInt())
        assertEquals(Color.WHITE, image.getPixel(250, 900))
    }

    @Test
    fun theScreenshotFillsWhatRoomThereIs() {
        assertEquals(Size(200f, 400f), fit(0.5f, Size(300f, 400f)))
        assertEquals(Size(300f, 150f), fit(2f, Size(300f, 400f)))
    }

    @Test
    fun aShakeIsAStrongMoveAtMostOnceASecond() {
        val filter = ShakeFilter()
        val second = 1_000_000_000L
        assertFalse("the device lying still", filter.isShake(0f, 9.81f, 0f, 0))
        assertTrue(filter.isShake(20f, 20f, 10f, second))
        assertFalse("the same shake", filter.isShake(20f, 20f, 10f, second + second / 2))
        assertTrue(filter.isShake(-30f, 0f, 0f, 2 * second + second / 2))
    }

    @Test
    fun aShakeOpensThePageWhichSendsTheFeedbackAndCloses() {
        val shakes = MutableSharedFlow<Unit>(extraBufferCapacity = 1)
        Server(201).use { server ->
            compose.setContent {
                SmileyfaceFeedback(url = server.url, route = { "/orders/103" }, shakes = shakes) {
                    Box(Modifier.fillMaxSize().background(ComposeColor.Green))
                }
            }
            shake(shakes)
            compose.waitUntil(5_000) {
                compose.onAllNodes(hasText("Draw on the screenshot")).fetchSemanticsNodes().isNotEmpty()
            }
            compose.onNodeWithText("Feedback").assertExists()
            compose.onNodeWithText("Send").assertIsNotEnabled()

            compose.onNodeWithText("What should be different?").performTextInput("The total is wrong")
            compose.onNodeWithText("Send").performClick()
            compose.waitUntil(10_000) { server.bodies.isNotEmpty() }
            compose.waitUntil(5_000) { compose.onAllNodes(hasText("Feedback")).fetchSemanticsNodes().isEmpty() }

            val body = server.bodies.single()
            assertTrue(body.contains("name=\"message\"\r\n\r\nThe total is wrong\r\n"))
            assertTrue(body.contains("name=\"route\"\r\n\r\n/orders/103\r\n"))
            assertTrue(body.contains("\u0089PNG"))
        }
    }

    @Test
    fun cancelClosesThePageAndTheMicrophoneIsThere() {
        val shakes = MutableSharedFlow<Unit>(extraBufferCapacity = 1)
        compose.setContent {
            SmileyfaceFeedback(url = "http://127.0.0.1:1/feedback", shakes = shakes) {
                Box(Modifier.fillMaxSize())
            }
        }
        shake(shakes)
        compose.waitUntil(5_000) { compose.onAllNodes(hasText("Cancel")).fetchSemanticsNodes().isNotEmpty() }
        compose.onNodeWithContentDescription("Dictate").assertExists()
        compose.onNodeWithText("Cancel").performClick()
        compose.waitUntil(5_000) { compose.onAllNodes(hasText("Cancel")).fetchSemanticsNodes().isEmpty() }
    }

    @Test
    fun theIntroShowsAsTheAppOpensOnceUntilItIsKeptAway() {
        var launch by mutableIntStateOf(0)
        compose.setContent {
            key(launch) {
                SmileyfaceFeedback(url = "") { Box(Modifier.fillMaxSize()) }
            }
        }
        compose.onNodeWithText("Shake it").assertIsDisplayed()
        compose.onNodeWithText("Got it").performClick()
        compose.waitUntil(5_000) { compose.onAllNodes(hasText("Shake it")).fetchSemanticsNodes().isEmpty() }

        // The app anew in the same launch: not again.
        compose.runOnIdle { launch++ }
        compose.onNodeWithText("Shake it").assertDoesNotExist()

        // The next launch: again, until "Don't show again" is ticked.
        FeedbackStore.resetLaunch()
        compose.runOnIdle { launch++ }
        compose.onNodeWithText("Shake it").assertIsDisplayed()
        compose.onNodeWithText("Don't show again").performClick()
        compose.onNodeWithText("Got it").performClick()
        compose.waitUntil(5_000) { compose.onAllNodes(hasText("Shake it")).fetchSemanticsNodes().isEmpty() }
        FeedbackStore.resetLaunch()
        compose.runOnIdle { launch++ }
        compose.onNodeWithText("Shake it").assertDoesNotExist()
    }

    @Test
    fun aShakeTakesTheIntroAwayAndOpensThePage() {
        val shakes = MutableSharedFlow<Unit>(extraBufferCapacity = 1)
        compose.setContent {
            SmileyfaceFeedback(url = "", shakes = shakes) { Box(Modifier.fillMaxSize()) }
        }
        compose.onNodeWithText("Shake it").assertIsDisplayed()
        shake(shakes)
        compose.waitUntil(5_000) { compose.onAllNodes(hasText("Cancel")).fetchSemanticsNodes().isNotEmpty() }
        compose.onNodeWithText("Shake it").assertDoesNotExist()
    }

    @Test
    fun aTapBesideTheIntroTakesItAway() {
        compose.setContent {
            SmileyfaceFeedback(url = "") { Box(Modifier.fillMaxSize()) }
        }
        compose.onNodeWithText("Shake it").performClick()
        compose.onNodeWithText("Shake it").assertIsDisplayed()
        compose.onRoot().performTouchInput { click(Offset(10f, 10f)) }
        compose.waitUntil(5_000) { compose.onAllNodes(hasText("Shake it")).fetchSemanticsNodes().isEmpty() }
    }

    @Test
    fun withoutAnIntroThereIsNone() {
        compose.setContent {
            SmileyfaceFeedback(url = "", intro = false) { Box(Modifier.fillMaxSize()) }
        }
        compose.onNodeWithText("Shake it").assertDoesNotExist()
    }
}
