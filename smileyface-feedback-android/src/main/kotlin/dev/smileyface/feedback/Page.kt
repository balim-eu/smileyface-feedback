package dev.smileyface.feedback

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.view.HapticFeedbackConstants
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.drag
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.isImeVisible
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.geometry.lerp
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke as Line
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.lerp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import kotlin.math.roundToInt
import kotlinx.coroutines.launch

private val EaseOutCubic = CubicBezierEasing(0.33f, 1f, 0.68f, 1f)

/** The size of the screenshot of [ratio] in [area], as large as it fits. */
internal fun fit(ratio: Float, area: Size): Size {
    val width = minOf(area.width, area.height * ratio)
    return Size(width, width / ratio)
}

/**
 * The feedback of phones and tablets, a page over the app: the screenshot shrinks from the screen into it to be
 * drawn on, under a header with Cancel and Send and over the inks and the message. Back and Cancel zoom it back out.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun FeedbackPage(
    session: FeedbackSession,
    texts: SmileyfaceFeedbackTexts,
    onClose: () -> Unit,
    account: @Composable () -> Unit = {},
) {
    val palette = Palette.current()
    val scope = rememberCoroutineScope()
    val view = LocalView.current
    val entrance = remember { Animatable(0f) }
    var page by remember { mutableStateOf<LayoutCoordinates?>(null) }
    var area by remember { mutableStateOf(Rect.Zero) }
    val typing = WindowInsets.isImeVisible

    LaunchedEffect(Unit) { entrance.animateTo(1f, tween(350, easing = EaseOutCubic)) }

    fun close() {
        session.dictation.finish()
        scope.launch {
            entrance.animateTo(0f, tween(250, easing = EaseOutCubic))
            onClose()
        }
    }

    fun send() {
        scope.launch {
            if (session.send()) {
                view.performHapticFeedback(
                    if (Build.VERSION.SDK_INT >=
                        30
                    ) {
                        HapticFeedbackConstants.CONFIRM
                    } else {
                        HapticFeedbackConstants.KEYBOARD_TAP
                    },
                )
                close()
            }
        }
    }

    BackHandler { if (!session.sending) close() }

    Box(
        Modifier
            .fillMaxSize()
            .onGloballyPositioned { page = it }
            .background(palette.background.copy(alpha = entrance.value))
            // Taps go to the page, not the app below it.
            .pointerInput(Unit) { awaitEachGesture { awaitFirstDown().consume() } },
    ) {
        Column(Modifier.fillMaxSize().imePadding()) {
            Header(
                texts = texts,
                sending = session.sending,
                canSend = session.canSend,
                onCancel = ::close,
                onSend = ::send,
                modifier = Modifier
                    .graphicsLayer { translationY = -(1 - entrance.value) * size.height * 2 }
                    .statusBarsPadding(),
            )
            Box(
                Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .padding(start = 24.dp, top = 4.dp, end = 24.dp, bottom = 16.dp)
                    .onGloballyPositioned { coordinates ->
                        page?.let { area = it.localBoundingBoxOf(coordinates) }
                    },
            )
            Footer(
                session = session,
                texts = texts,
                typing = typing,
                account = account,
                modifier = Modifier.graphicsLayer { translationY = (1 - entrance.value) * size.height },
            )
        }
        if (area != Rect.Zero) {
            val pageSize = page?.size?.let { Size(it.width.toFloat(), it.height.toFloat()) } ?: Size.Zero
            val fitted = fit(session.ratio, area.size)
            val target = Rect(
                Offset(area.center.x - fitted.width / 2, area.center.y - fitted.height / 2),
                fitted,
            )
            val at = lerp(Rect(Offset.Zero, pageSize), target, entrance.value)
            ScreenshotCanvas(
                session = session,
                hint = if (typing) null else texts.hint,
                palette = palette,
                shown = entrance.value,
                modifier = Modifier
                    .offset { IntOffset(at.left.roundToInt(), at.top.roundToInt()) }
                    .size(with(LocalDensity.current) { DpSize(at.width.toDp(), at.height.toDp()) }),
            )
        }
    }
}

@Composable
private fun Header(
    texts: SmileyfaceFeedbackTexts,
    sending: Boolean,
    canSend: Boolean,
    onCancel: () -> Unit,
    onSend: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Box(modifier.fillMaxWidth().height(56.dp).padding(horizontal = 8.dp)) {
        TextButton(
            texts.cancel,
            enabled = !sending,
            onClick = onCancel,
            modifier = Modifier.align(Alignment.CenterStart),
        )
        BasicText(
            texts.title,
            modifier = Modifier.align(Alignment.Center),
            style = TextStyle(
                fontFamily = Fonts.heading,
                fontWeight = FontWeight.Bold,
                fontSize = 19.sp,
                color = Palette.current().text,
            ),
        )
        SendButton(
            if (sending) texts.sending else texts.send,
            enabled = canSend,
            onClick = onSend,
            modifier = Modifier.align(Alignment.CenterEnd),
        )
    }
}

@Composable
private fun ScreenshotCanvas(
    session: FeedbackSession,
    hint: String?,
    palette: Palette,
    shown: Float,
    modifier: Modifier = Modifier,
) {
    val shape = RoundedCornerShape(lerp(0.dp, 16.dp, shown))
    val image = remember(session.screenshot) { session.screenshot.asImageBitmap() }
    Box(
        modifier
            .shadow(8.dp * shown, shape, ambientColor = palette.shadow, spotColor = palette.shadow)
            .clip(shape)
            .border(1.dp, palette.line.copy(alpha = shown), shape)
            .semantics { contentDescription = hint.orEmpty() }
            .pointerInput(session) {
                awaitEachGesture {
                    val down = awaitFirstDown()
                    if (session.sending) return@awaitEachGesture
                    val size = Size(size.width.toFloat(), size.height.toFloat())
                    fun at(position: Offset) = Offset(position.x / size.width, position.y / size.height)
                    session.draw(at(down.position), starting = true)
                    drag(down.id) { change ->
                        session.draw(at(change.position), starting = false)
                        change.consume()
                    }
                }
            },
    ) {
        Image(
            image,
            contentDescription = null,
            contentScale = ContentScale.FillBounds,
            modifier = Modifier.fillMaxSize(),
        )
        Canvas(Modifier.fillMaxSize()) {
            for (stroke in session.strokes) {
                if (stroke.points.size == 1) {
                    val point = stroke.points.first()
                    drawCircle(
                        stroke.ink.color,
                        Stroke.width(size) / 2,
                        Offset(point.x * size.width, point.y * size.height),
                    )
                } else {
                    drawPath(
                        stroke.path(size),
                        stroke.ink.color,
                        style = Line(width = Stroke.width(size), cap = StrokeCap.Round, join = StrokeJoin.Round),
                    )
                }
            }
        }
        if (hint != null && session.strokes.isEmpty()) {
            BasicText(
                hint,
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .padding(bottom = 12.dp)
                    .graphicsLayer { alpha = shown }
                    .background(palette.text.copy(alpha = 0.85f), CircleShape)
                    .padding(horizontal = 12.dp, vertical = 4.dp),
                style = TextStyle(
                    fontFamily = Fonts.text,
                    fontWeight = FontWeight.SemiBold,
                    fontSize = 12.sp,
                    color = palette.background,
                ),
            )
        }
    }
}

@Composable
private fun Footer(
    session: FeedbackSession,
    texts: SmileyfaceFeedbackTexts,
    typing: Boolean,
    account: @Composable () -> Unit,
    modifier: Modifier = Modifier,
) {
    val palette = Palette.current()
    Column(modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        AnimatedVisibility(visible = !typing, enter = fadeIn(), exit = fadeOut() + shrinkVertically()) {
            Tools(session, texts, Modifier.padding(bottom = 12.dp))
        }
        Column(
            Modifier
                .fillMaxWidth()
                .shadow(20.dp, RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp), spotColor = palette.shadow)
                .background(palette.surface, RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp))
                .padding(16.dp)
                .navigationBarsPadding(),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            // Who sends it above the message: the account signed in, else Anonymous.
            account()
            Composer(session, texts)
        }
    }
}

@Composable
private fun Tools(session: FeedbackSession, texts: SmileyfaceFeedbackTexts, modifier: Modifier = Modifier) {
    val palette = Palette.current()
    Row(
        modifier
            .shadow(6.dp, CircleShape, spotColor = palette.shadow)
            .background(palette.surface, CircleShape)
            .border(1.dp, palette.line, CircleShape)
            .padding(horizontal = 6.dp, vertical = 2.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        for (ink in Ink.entries) {
            val selected = session.ink == ink
            Box(
                Modifier
                    .size(DpSize(40.dp, 40.dp))
                    .semantics { this.selected = selected }
                    .clickable(enabled = !session.sending, role = Role.RadioButton) { session.ink = ink },
                contentAlignment = Alignment.Center,
            ) {
                Box(
                    Modifier
                        .size(DpSize(30.dp, 30.dp))
                        .border(2.dp, if (selected) palette.text else Color.Transparent, CircleShape)
                        .padding(3.dp)
                        .background(ink.color, CircleShape)
                        .border(1.dp, palette.line, CircleShape),
                )
            }
        }
        Box(Modifier.padding(horizontal = 6.dp).size(DpSize(1.dp, 24.dp)).background(palette.line))
        TextButton(texts.undo, enabled = !session.sending && session.strokes.isNotEmpty(), onClick = session::undo)
    }
}

@Composable
private fun Composer(session: FeedbackSession, texts: SmileyfaceFeedbackTexts) {
    val palette = Palette.current()
    val context = LocalContext.current
    val note = when {
        session.failed -> texts.failed to palette.error
        session.dictation.listening -> texts.listening to palette.muted
        session.dictation.unavailable -> texts.speechUnavailable to palette.muted
        else -> null
    }
    val dictate = { session.dictation.start(session.message) { session.message = it } }
    val microphone = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) dictate() else session.dictation.deny()
    }
    note?.let { (text, color) ->
        BasicText(text, style = TextStyle(fontFamily = Fonts.text, fontSize = 13.sp, color = color))
    }
    Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        MessageField(session, texts.message, Modifier.weight(1f))
        MicButton(
            listening = session.dictation.listening,
            enabled = !session.sending,
            label = if (session.dictation.listening) texts.stopDictating else texts.dictate,
            onClick = {
                when {
                    session.dictation.listening -> session.dictation.stop()

                    ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) ==
                        PackageManager.PERMISSION_GRANTED -> dictate()

                    else -> microphone.launch(Manifest.permission.RECORD_AUDIO)
                }
            },
        )
    }
}

@Composable
private fun MessageField(session: FeedbackSession, hint: String, modifier: Modifier = Modifier) {
    val palette = Palette.current()
    val interaction = remember { MutableInteractionSource() }
    val focused by interaction.collectIsFocusedAsState()
    val style = TextStyle(fontFamily = Fonts.text, fontSize = 16.sp, color = palette.text)
    BasicTextField(
        value = session.message,
        onValueChange = { session.message = it },
        modifier = modifier,
        enabled = !session.sending,
        textStyle = style,
        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
        minLines = 2,
        maxLines = 4,
        interactionSource = interaction,
        cursorBrush = SolidColor(palette.text),
        decorationBox = { field ->
            Box(
                Modifier
                    .background(palette.background, RoundedCornerShape(14.dp))
                    .border(
                        if (focused) 1.5.dp else 1.dp,
                        if (focused) palette.text else palette.line,
                        RoundedCornerShape(14.dp),
                    )
                    .padding(horizontal = 12.dp, vertical = 10.dp),
            ) {
                if (session.message.isEmpty()) BasicText(hint, style = style.copy(color = palette.muted))
                field()
            }
        },
    )
}

/** Dictates the message: ghost while it waits, red with a stop sign while it listens. */
@Composable
private fun MicButton(listening: Boolean, enabled: Boolean, label: String, onClick: () -> Unit) {
    val palette = Palette.current()
    val color = if (listening) Color.White else palette.text.copy(alpha = if (enabled) 1f else 0.35f)
    Box(
        Modifier
            .size(DpSize(44.dp, 44.dp))
            .background(if (listening) palette.error else palette.background, CircleShape)
            .border(1.dp, if (listening) palette.error else palette.line, CircleShape)
            .clip(CircleShape)
            .clickable(enabled = enabled, role = Role.Button, onClick = onClick)
            .semantics { contentDescription = label },
        contentAlignment = Alignment.Center,
    ) {
        Canvas(Modifier.size(DpSize(20.dp, 20.dp))) {
            val w = size.width
            val h = size.height
            if (listening) {
                drawRoundRect(
                    color,
                    topLeft = Offset(w * 0.25f, h * 0.25f),
                    size = Size(w * 0.5f, h * 0.5f),
                    cornerRadius = CornerRadius(w * 0.1f),
                )
            } else {
                val line = Line(width = w * 0.1f, cap = StrokeCap.Round)
                drawRoundRect(
                    color,
                    topLeft = Offset(w * 0.35f, h * 0.08f),
                    size = Size(w * 0.3f, h * 0.5f),
                    cornerRadius = CornerRadius(w * 0.15f),
                    style = line,
                )
                drawArc(
                    color,
                    startAngle = 0f,
                    sweepAngle = 180f,
                    useCenter = false,
                    topLeft = Offset(w * 0.2f, h * 0.24f),
                    size = Size(w * 0.6f, h * 0.5f),
                    style = line,
                )
                drawLine(color, Offset(w / 2, h * 0.74f), Offset(w / 2, h * 0.92f), w * 0.1f, StrokeCap.Round)
            }
        }
    }
}

/** A button of text, like Cancel and Undo, faded while it can't be pressed. */
@Composable
internal fun TextButton(label: String, enabled: Boolean, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val palette = Palette.current()
    BasicText(
        label,
        modifier = modifier
            .clip(RoundedCornerShape(10.dp))
            .clickable(enabled = enabled, role = Role.Button, onClick = onClick)
            .padding(horizontal = 12.dp, vertical = 10.dp),
        style = TextStyle(
            fontFamily = Fonts.text,
            fontWeight = FontWeight.Medium,
            fontSize = 16.sp,
            color = palette.text.copy(alpha = if (enabled) 1f else 0.35f),
        ),
    )
}

/**
 * The send button of the smileyface app's chat composer and the website: a yellow pill with the label in ink, an ink
 * border in light mode, lighter while pressed and faded while there is nothing to send.
 */
@Composable
internal fun SendButton(label: String, enabled: Boolean, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val palette = Palette.current()
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val fill = if (pressed) lerp(palette.accent, Color.White, 0.25f) else palette.accent
    BasicText(
        label,
        modifier = modifier
            .padding(horizontal = 8.dp, vertical = 6.dp)
            .graphicsLayer { alpha = if (enabled) 1f else 0.45f }
            .clip(CircleShape)
            .background(fill, CircleShape)
            .border(2.dp, if (palette.dark) fill else palette.text, CircleShape)
            .clickable(interaction, indication = null, enabled = enabled, role = Role.Button, onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 7.dp),
        style = TextStyle(
            fontFamily = Fonts.text,
            fontWeight = FontWeight.Bold,
            fontSize = 15.sp,
            color = palette.onAccent,
        ),
    )
}
