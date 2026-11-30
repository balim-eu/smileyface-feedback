package dev.smileyface.feedback

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

/** Turns what the tester says into text after the message, with the speech recognition of the device. */
internal class Dictation(private val context: Context) {
    var listening by mutableStateOf(false)
        private set

    /** Whether there is no speech recognition, or the microphone is not allowed, found on the first start. */
    var unavailable by mutableStateOf(false)
        private set

    private var recognizer: SpeechRecognizer? = null

    /** Listens until [stop] or a pause, giving [onText] the message: [message] with what was said after it. */
    fun start(message: String, onText: (String) -> Unit) {
        if (listening) return
        if (!SpeechRecognizer.isRecognitionAvailable(context)) {
            unavailable = true
            return
        }
        unavailable = false
        val before = message.trim()
        fun text(results: Bundle?) = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            ?.firstOrNull()
            ?.let { if (before.isEmpty()) it else "$before $it" }
        val recognizer = SpeechRecognizer.createSpeechRecognizer(context)
        recognizer.setRecognitionListener(
            object : RecognitionListener {
                override fun onPartialResults(partialResults: Bundle?) {
                    text(partialResults)?.let(onText)
                }

                override fun onResults(results: Bundle?) {
                    text(results)?.let(onText)
                    finish()
                }

                override fun onError(error: Int) {
                    if (error == SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS) unavailable = true
                    finish()
                }

                override fun onReadyForSpeech(params: Bundle?) = Unit

                override fun onBeginningOfSpeech() = Unit

                override fun onRmsChanged(rmsdB: Float) = Unit

                override fun onBufferReceived(buffer: ByteArray?) = Unit

                override fun onEndOfSpeech() = Unit

                override fun onEvent(eventType: Int, params: Bundle?) = Unit
            },
        )
        this.recognizer = recognizer
        listening = true
        recognizer.startListening(
            Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                .putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true),
        )
    }

    /** Stops listening; what was said last still comes. */
    fun stop() {
        listening = false
        recognizer?.stopListening()
    }

    /** Says the microphone is not allowed. */
    fun deny() {
        unavailable = true
    }

    fun finish() {
        listening = false
        recognizer?.destroy()
        recognizer = null
    }
}
