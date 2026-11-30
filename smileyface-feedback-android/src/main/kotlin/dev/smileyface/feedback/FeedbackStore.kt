package dev.smileyface.feedback

import android.content.Context
import androidx.annotation.VisibleForTesting
import androidx.core.content.edit

/** What the feedback keeps for the app in its preferences: whether the intro is to show. */
internal class FeedbackStore(context: Context) {
    private val preferences = context.getSharedPreferences("smileyface-feedback", Context.MODE_PRIVATE)

    /**
     * Whether the intro is to show as the app opens: until the tester ticks "Don't show again", once each time the app
     * starts.
     */
    val introDue: Boolean get() = !introShown && !preferences.getBoolean(INTRO_HIDDEN, false)

    /** The intro showed since the app started. */
    fun markIntroShown() {
        introShown = true
    }

    /** The tester ticked "Don't show again". */
    fun hideIntro() {
        preferences.edit { putBoolean(INTRO_HIDDEN, true) }
    }

    companion object {
        private const val INTRO_HIDDEN = "intro-hidden"

        /** Whether the intro showed since the app started: it shows as the app opens, not again on every screen. */
        @Volatile
        private var introShown = false

        /** The intro as if the app just started, for tests. */
        @VisibleForTesting
        fun resetLaunch() {
            introShown = false
        }
    }
}
