import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:smileyface_feedback/src/drawing.dart';
import 'package:smileyface_feedback/src/palette.dart';
import 'package:smileyface_feedback/src/session.dart';
import 'package:smileyface_feedback/src/texts.dart';

const _duration = Duration(milliseconds: 250);

/// The screenshot in its frame, which it zooms into from [origin], where the
/// app was on the screen, as [entrance] goes from 0 to 1, and out again.
class FeedbackScreenshot extends StatelessWidget {
  const new({
    required this.frame,
    required this.session,
    required this.origin,
    required this.entrance,
    required this.hint,
    super.key,
  });

  final GlobalKey frame;

  final FeedbackSession session;

  final Rect origin;

  final Animation<double> entrance;

  /// What the screenshot says until the tester draws on it, nothing while
  /// null.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final screenshot = session.screenshot;

    return AspectRatio(
      aspectRatio: screenshot.width / screenshot.height,
      child: Flow(
        key: frame,
        clipBehavior: Clip.none,
        delegate: _ZoomDelegate(zoom: entrance, from: origin, frame: frame),
        children: [
          LayoutBuilder(
            builder: (context, constraints) => AnimatedBuilder(
              animation: entrance,
              builder: (context, child) {
                final t = entrance.value;
                final width = constraints.maxWidth;
                final scale = width == 0
                    ? 1.0
                    : ui.lerpDouble(origin.width, width, t)! / width;
                final radius = BorderRadius.circular(
                  ui.lerpDouble(40, 16, t)! / scale,
                );
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: palette.shadow.withValues(
                          alpha: palette.shadow.a * 0.6 * t,
                        ),
                        offset: const Offset(0, 4),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: palette.line.withValues(alpha: palette.line.a * t),
                    ),
                  ),
                  child: ClipRRect(borderRadius: radius, child: child),
                );
              },
              child: _Canvas(session: session, entrance: entrance, hint: hint),
            ),
          ),
        ],
      ),
    );
  }
}

class _Canvas extends StatelessWidget {
  const new({
    required this.session,
    required this.entrance,
    required this.hint,
  });

  final FeedbackSession session;

  final Animation<double> entrance;

  final String? hint;

  @override
  Widget build(BuildContext context) {
    final drawing = session.drawing;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        Offset at(Offset position) =>
            Offset(position.dx / size.width, position.dy / size.height);
        final enabled = !session.sending;

        return MouseRegion(
          cursor: enabled ? SystemMouseCursors.precise : MouseCursor.defer,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: enabled
                ? (details) =>
                      drawing.start(at(details.localPosition), session.ink)
                : null,
            onPanUpdate: enabled
                ? (details) => drawing.extend(at(details.localPosition))
                : null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RawImage(image: session.screenshot, fit: BoxFit.fill),
                FadeTransition(
                  opacity: entrance,
                  child: CustomPaint(painter: FeedbackPainter(drawing)),
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 12,
                  child: FadeTransition(
                    opacity: entrance,
                    child: ListenableBuilder(
                      listenable: drawing,
                      builder: (context, child) => _Hint(
                        text: hint ?? '',
                        shown: hint != null && drawing.isEmpty,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Hint extends StatelessWidget {
  const new({required this.text, required this.shown});

  final String text;

  final bool shown;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);

    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: _duration,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.text.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.background,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoomDelegate extends FlowDelegate {
  new({required this.zoom, required this.from, required this.frame})
    : super(repaint: zoom);

  final Animation<double> zoom;

  final Rect from;

  final GlobalKey frame;

  @override
  void paintChildren(FlowPaintingContext context) {
    final flow = frame.currentContext?.findRenderObject();
    final t = zoom.value;
    if (t >= 1 ||
        context.size.isEmpty ||
        flow is! RenderBox ||
        !flow.attached) {
      context.paintChild(0);
      return;
    }
    final to = flow.localToGlobal(Offset.zero) & context.size;
    final at = Rect.lerp(from, to, t)!;
    context.paintChild(
      0,
      transform: Matrix4.translationValues(
        at.left - to.left,
        at.top - to.top,
        0,
      )..scaleByDouble(at.width / to.width, at.height / to.height, 1, 1),
    );
  }

  @override
  bool shouldRepaint(_ZoomDelegate oldDelegate) =>
      oldDelegate.zoom != zoom ||
      oldDelegate.from != from ||
      oldDelegate.frame != frame;
}

/// The inks to draw with and Undo, on a pill.
class FeedbackTools extends StatelessWidget {
  const new({required this.texts, required this.session, super.key});

  final SmileyfaceFeedbackTexts texts;

  final FeedbackSession session;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final enabled = !session.sending;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.line),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            offset: const Offset(0, 2),
            blurRadius: 12,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final color in inks)
              _InkButton(
                color: color,
                selected: color == session.ink,
                onTap: enabled ? () => session.ink = color : null,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: SizedBox(
                width: 1,
                height: 24,
                child: ColoredBox(color: palette.line),
              ),
            ),
            ListenableBuilder(
              listenable: session.drawing,
              builder: (context, child) => FeedbackTextButton(
                label: texts.undo,
                onPressed: !enabled || session.drawing.isEmpty
                    ? null
                    : session.drawing.undo,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InkButton extends StatelessWidget {
  const new({required this.color, required this.selected, required this.onTap});

  final Color color;

  final bool selected;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);

    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: MouseRegion(
        cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: 40,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 30,
                height: 30,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? palette.text : const Color(0x00000000),
                    width: 2,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.line),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The message, typed or dictated, in a field with what went wrong or that it
/// listens and the microphone at its foot. It grows from [minLines] to
/// [maxLines], or fills the height it has with [expand], e.g. beside the
/// screenshot of the dialog.
class FeedbackComposer extends StatelessWidget {
  const new({
    required this.texts,
    required this.session,
    this.minLines = 2,
    this.maxLines = 4,
    this.expand = false,
    super.key,
  });

  final SmileyfaceFeedbackTexts texts;

  final FeedbackSession session;

  /// The lines the field shows at least.
  final int minLines;

  /// The lines the field grows to.
  final int maxLines;

  /// Whether the field fills the height it has.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final dictation = session.dictation;
    final focused = session.focus.hasFocus;
    final note = switch (session) {
      FeedbackSession(failed: true) => (texts.failed, palette.error),
      _ when dictation.listening => (texts.listening, palette.muted),
      _ when dictation.unavailable => (texts.speechUnavailable, palette.muted),
      _ => null,
    };
    final field = _MessageField(
      hint: texts.message,
      session: session,
      minLines: minLines,
      maxLines: maxLines,
      expand: expand,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: focused ? palette.focus : palette.line),
        boxShadow: [
          BoxShadow(
            color: focused ? palette.focusRing : palette.focusRing.withAlpha(0),
            spreadRadius: 3,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (expand) Expanded(child: field) else field,
          const SizedBox(height: 6),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  note?.$1 ?? '',
                  style: TextStyle(
                    color: note?.$2 ?? palette.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              FeedbackMicButton(texts: texts, session: session),
            ],
          ),
        ],
      ),
    );
  }
}

class _MessageField extends StatelessWidget {
  const new({
    required this.hint,
    required this.session,
    required this.minLines,
    required this.maxLines,
    required this.expand,
  });

  final String hint;

  final FeedbackSession session;

  final int minLines;

  final int maxLines;

  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final style = DefaultTextStyle.of(context).style
        .copyWith(fontSize: 16, height: 1.45);
    final message = session.message;

    // A tap anywhere on the field puts the cursor into it.
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: session.focus.requestFocus,
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Stack(
          children: [
            if (message.text.isEmpty)
              IgnorePointer(
                child: Text(hint, style: style.copyWith(color: palette.muted)),
              ),
            EditableText(
              controller: message,
              focusNode: session.focus,
              readOnly: session.sending,
              style: style,
              cursorColor: palette.text,
              backgroundCursorColor: palette.muted,
              selectionColor: palette.accent.withValues(alpha: 0.45),
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              expands: expand,
              minLines: expand ? null : minLines,
              maxLines: expand ? null : maxLines,
            ),
          ],
        ),
      ),
    );
  }
}

/// Dictates the message, at the foot of its field: a ghost microphone while it
/// waits, red with a stop sign while it listens.
class FeedbackMicButton extends StatelessWidget {
  const new({required this.texts, required this.session, super.key});

  final SmileyfaceFeedbackTexts texts;

  final FeedbackSession session;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final dictation = session.dictation;
    final listening = dictation.listening;
    final onTap = session.sending
        ? null
        : listening
        ? dictation.stop
        : () => dictation.start(session.message);

    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: listening ? texts.stopDictating : texts.dictate,
      child: MouseRegion(
        cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: listening ? palette.error : palette.error.withAlpha(0),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: CustomPaint(
                size: const Size.square(20),
                painter: _MicPainter(
                  color: listening
                      ? const Color(0xFFFFFFFF)
                      : palette.text.withValues(
                          alpha: onTap == null ? 0.35 : 1,
                        ),
                  listening: listening,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MicPainter extends CustomPainter {
  new({required this.color, required this.listening});

  final Color color;

  final bool listening;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (listening) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: size.center(Offset.zero),
            width: w * 0.5,
            height: h * 0.5,
          ),
          Radius.circular(w * 0.1),
        ),
        Paint()..color = color,
      );
      return;
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.1
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.35, h * 0.08, w * 0.3, h * 0.5),
          Radius.circular(w * 0.15),
        ),
        paint,
      )
      ..drawArc(
        Rect.fromLTWH(w * 0.2, h * 0.24, w * 0.6, h * 0.5),
        0,
        pi,
        false,
        paint,
      )
      ..drawLine(Offset(w / 2, h * 0.74), Offset(w / 2, h * 0.92), paint);
  }

  @override
  bool shouldRepaint(_MicPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.listening != listening;
}

/// A button of text, like Cancel and Undo, faded while it can't be pressed.
class FeedbackTextButton extends StatelessWidget {
  const new({required this.label, required this.onPressed, super.key});

  final String label;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);

    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: MouseRegion(
        cursor: onPressed == null
            ? MouseCursor.defer
            : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                color: palette.text.withValues(
                  alpha: onPressed == null ? 0.35 : 1,
                ),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The send button of the smileyface app's chat composer and the website: a
/// yellow pill with the label in ink, an ink border in light mode, lighter
/// while pressed and faded while there is nothing to send.
class FeedbackSendButton extends StatefulWidget {
  const new({required this.label, required this.onPressed, super.key});

  final String label;

  final VoidCallback? onPressed;

  @override
  State<FeedbackSendButton> createState() => _FeedbackSendButtonState();
}

class _FeedbackSendButtonState extends State<FeedbackSendButton> {
  var _pressed = false;

  void _press(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final onPressed = widget.onPressed;
    final enabled = onPressed != null;
    final color = _pressed && enabled
        ? Color.lerp(palette.accent, const Color(0xFFFFFFFF), 0.25)!
        : palette.accent;

    return Semantics(
      button: true,
      enabled: enabled,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onEnter: (_) => _press(true),
        onExit: (_) => _press(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _press(true),
          onTapUp: (_) => _press(false),
          onTapCancel: () => _press(false),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: AnimatedOpacity(
              opacity: enabled ? 1 : 0.45,
              duration: const Duration(milliseconds: 150),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(999),
                  border: palette == FeedbackPalette.light
                      ? Border.all(color: palette.text, width: 2)
                      : Border.all(color: color, width: 2),
                ),
                child: Text(
                  widget.label,
                  style: TextStyle(
                    color: palette.onAccent,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
