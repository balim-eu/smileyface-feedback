package dev.smileyface.feedback

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight

/**
 * The look of smileyface.dev, apart from the app's theme: ink #141414, cream #FBFAF6, paper #FFFFFF, line #E6E3DA
 * and yellow #FFC93C. Dark mode follows the dark sections of the website: ink background, cream text and yellow
 * buttons.
 */
@Immutable
internal data class Palette(
    val background: Color,
    val surface: Color,
    val text: Color,
    val muted: Color,
    val line: Color,
    val shadow: Color,
    /** Over the app behind the intro. */
    val barrier: Color,
    val error: Color,
    val dark: Boolean,
    val accent: Color = Color(0xFFFFC93C),
    val onAccent: Color = Color(0xFF141414),
) {
    companion object {
        val Light = Palette(
            background = Color(0xFFFBFAF6),
            surface = Color(0xFFFFFFFF),
            text = Color(0xFF141414),
            muted = Color(0xFF6E6B62),
            line = Color(0xFFE6E3DA),
            shadow = Color(0x29141414),
            barrier = Color(0x52141414),
            error = Color(0xFFD92D20),
            dark = false,
        )

        val Dark = Palette(
            background = Color(0xFF141414),
            surface = Color(0xFF1E1D1B),
            text = Color(0xFFFBFAF6),
            muted = Color(0xFFB8B4A8),
            line = Color(0xFF3A3833),
            shadow = Color(0x80000000),
            barrier = Color(0x99000000),
            error = Color(0xFFFF6467),
            dark = true,
        )

        @Composable
        fun current(): Palette = if (isSystemInDarkTheme()) Dark else Light
    }
}

/** Bricolage Grotesque for headings and Figtree for text, the fonts of smileyface.dev. */
internal object Fonts {
    private fun weights(font: Int) = FontFamily(
        listOf(400, 500, 600, 700).map { weight ->
            Font(font, FontWeight(weight), variationSettings = FontVariation.Settings(FontVariation.weight(weight)))
        },
    )

    val heading = weights(R.font.bricolage_grotesque)

    val text = weights(R.font.figtree)
}
