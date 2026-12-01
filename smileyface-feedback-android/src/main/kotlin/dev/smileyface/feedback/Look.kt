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
 * The look of smileyface, as smileyface-dev's tokens, apart from the app's theme: light is ink #141414 on cream
 * #FBFAF6 with white cards and line #E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and line #232326, the
 * yellow #FFC93C of the smiley in both. Light or dark as the device is.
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
    /** What stands on [error], e.g. the microphone while it listens. */
    val onError: Color,
    /** What stands on [accent]. */
    val onAccent: Color,
    val dark: Boolean,
    val accent: Color = Color(0xFFFFC93C),
    /** The accent while Send is pressed. */
    val accentPressed: Color = Color(0xFFFFD76A),
) {
    companion object {
        val Light = Palette(
            background = Color(0xFFFBFAF6),
            surface = Color(0xFFFFFFFF),
            text = Color(0xFF141414),
            muted = Color(0xFF5C5C62),
            line = Color(0xFFE4DFD2),
            shadow = Color(0x29141414),
            barrier = Color(0x520A0A0B),
            error = Color(0xFFD92D20),
            onError = Color(0xFFFFFFFF),
            onAccent = Color(0xFF141414),
            dark = false,
        )

        val Dark = Palette(
            background = Color(0xFF0A0A0B),
            surface = Color(0xFF111113),
            text = Color(0xFFEDEDEF),
            muted = Color(0xFFA1A1A6),
            line = Color(0xFF232326),
            shadow = Color(0x80000000),
            barrier = Color(0x99050506),
            error = Color(0xFFFF6467),
            onError = Color(0xFF0A0A0B),
            onAccent = Color(0xFF0A0A0B),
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
