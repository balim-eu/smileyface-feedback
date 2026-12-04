package dev.smileyface.feedback

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.PI
import kotlin.math.sin

/**
 * The intro as the app opens, in the middle of the screen over the dimmed app: to shake the device for feedback, a
 * checkbox that keeps it away from then on, and Got it. Got it, a tap beside it, back and a shake, which opens the
 * feedback, take it away.
 */
@Composable
internal fun ShakeIntro(
    texts: SmileyfaceFeedbackTexts,
    dontShowAgain: Boolean,
    onDontShowAgain: (Boolean) -> Unit,
    onGotIt: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val palette = Palette.current()
    val shape = RoundedCornerShape(20.dp)
    Column(
        modifier
            .widthIn(max = 420.dp)
            .shadow(20.dp, shape, ambientColor = palette.shadow, spotColor = palette.shadow)
            .background(palette.surface, shape)
            .border(1.dp, palette.line, shape)
            .padding(start = 18.dp, top = 18.dp, end = 14.dp, bottom = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            ShakingPhone(palette)
            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                BasicText(
                    texts.shakeTitle,
                    modifier = Modifier.semantics { heading() },
                    style = TextStyle(
                        fontFamily = Fonts.heading,
                        fontWeight = FontWeight.Bold,
                        fontSize = 17.sp,
                        color = palette.text,
                    ),
                )
                BasicText(
                    texts.shakeBody,
                    style = TextStyle(
                        fontFamily = Fonts.text,
                        fontSize = 14.sp,
                        lineHeight = 20.sp,
                        color = palette.muted,
                    ),
                )
            }
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Row(
                Modifier
                    .weight(1f)
                    .toggleable(value = dontShowAgain, role = Role.Checkbox, onValueChange = onDontShowAgain)
                    .padding(vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Checkbox(checked = dontShowAgain, palette = palette)
                BasicText(
                    texts.dontShowAgain,
                    style = TextStyle(
                        fontFamily = Fonts.text,
                        fontWeight = FontWeight.Medium,
                        fontSize = 13.sp,
                        color = palette.muted,
                    ),
                )
            }
            SendButton(texts.gotIt, enabled = true, onClick = onGotIt)
        }
    }
}

/** A box to tick, ink while ticked. */
@Composable
private fun Checkbox(checked: Boolean, palette: Palette, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(5.dp)
    Box(
        modifier
            .size(18.dp)
            .background(if (checked) palette.text else palette.surface, shape)
            .border(1.5.dp, if (checked) palette.text else palette.muted, shape)
            .drawBehind {
                if (!checked) return@drawBehind
                val tick = Path().apply {
                    moveTo(size.width * 0.24f, size.height * 0.52f)
                    lineTo(size.width * 0.43f, size.height * 0.7f)
                    lineTo(size.width * 0.76f, size.height * 0.32f)
                }
                drawPath(
                    tick,
                    palette.surface,
                    style = Stroke(width = 2.dp.toPx(), cap = StrokeCap.Round, join = StrokeJoin.Round),
                )
            },
    )
}

/** A phone that shakes now and then, the picture of the intro: three quick shakes, then still. */
@Composable
private fun ShakingPhone(palette: Palette, modifier: Modifier = Modifier) {
    val round = rememberInfiniteTransition(label = "shake")
    val phase by round.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(tween(1600, easing = LinearEasing)),
        label = "phase",
    )
    // On the square of smileyface's logo, its corners 0.2237 of its side.
    Box(
        modifier.size(44.dp).background(palette.accent, RoundedCornerShape(44.dp * 0.2237f)),
        contentAlignment = Alignment.Center,
    ) {
        Canvas(
            Modifier
                .size(16.dp, 24.dp)
                .graphicsLayer {
                    val t = phase * 3
                    rotationZ = if (t < 1f) (sin(t * 3 * 2 * PI) * 12.6 * (1 - t)).toFloat() else 0f
                },
        ) {
            val stroke = 2.dp.toPx()
            drawRoundRect(
                palette.onAccent,
                topLeft = Offset(stroke / 2, stroke / 2),
                size = Size(size.width - stroke, size.height - stroke),
                cornerRadius = CornerRadius(4.dp.toPx()),
                style = Stroke(stroke),
            )
            drawLine(
                palette.onAccent,
                Offset(size.width * 0.38f, size.height - 4.dp.toPx()),
                Offset(size.width * 0.62f, size.height - 4.dp.toPx()),
                strokeWidth = stroke,
                cap = StrokeCap.Round,
            )
        }
    }
}
