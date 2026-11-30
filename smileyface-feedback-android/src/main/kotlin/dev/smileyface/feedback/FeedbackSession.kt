package dev.smileyface.feedback

import android.graphics.Bitmap
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.geometry.Offset
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * One feedback, from the screenshot to sending it: the lines on the screenshot, the message, typed or dictated, and
 * whether it is being sent.
 */
@Stable
internal class FeedbackSession(
    val screenshot: Bitmap,
    val dictation: Dictation,
    private val deliver: suspend (message: String, screenshot: ByteArray) -> Boolean,
) {
    val strokes = mutableStateListOf<Stroke>()

    /** The ink new lines are drawn with. */
    var ink by mutableStateOf(Ink.Red)

    var message by mutableStateOf("")

    var sending by mutableStateOf(false)
        private set

    /** Whether the last send failed. */
    var failed by mutableStateOf(false)
        private set

    /** The width over the height of the screenshot. */
    val ratio: Float get() = screenshot.width.toFloat() / screenshot.height.coerceAtLeast(1)

    /** Whether there is a message and nothing that stands in the way. */
    val canSend: Boolean get() = !sending && !dictation.listening && message.isNotBlank()

    fun draw(point: Offset, starting: Boolean) {
        if (starting || strokes.isEmpty()) {
            strokes.add(Stroke(ink, listOf(point)))
        } else {
            strokes[strokes.lastIndex] = strokes.last().let { it.copy(points = it.points + point) }
        }
    }

    fun undo() {
        strokes.removeLastOrNull()
    }

    /** Sends the message and the screenshot with its lines; whether it was sent. It stays sending once sent. */
    suspend fun send(): Boolean {
        if (!canSend) return false
        sending = true
        failed = false
        val lines = strokes.toList()
        val png = withContext(Dispatchers.Default) { render(screenshot, lines) }
        val sent = deliver(message.trim(), png)
        if (!sent) {
            sending = false
            failed = true
        }
        return sent
    }
}
