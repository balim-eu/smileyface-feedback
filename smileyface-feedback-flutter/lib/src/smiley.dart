import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:smileyface_feedback/src/palette.dart';
import 'package:smileyface_feedback/src/store.dart';
import 'package:smileyface_feedback/src/texts.dart';

/// The diameter of the smiley.
const _size = 48.0;

/// How close the smiley comes to the edges of the window.
const _margin = 20.0;

/// One round of the smiley: a pulse, its sparkles twinkling, a blink.
const _period = Duration(milliseconds: 4200);

/// The diameter of the button that puts the smiley back into its corner, a
/// badge at its bottom right, and how far its center is right of and below
/// the smiley's.
const _resetSize = 24.0;
const _resetOffset = 22.0;

/// How far the badge reaches beyond the smiley's right and bottom edges.
const _resetOverhang = _resetOffset + _resetSize / 2 - _size / 2;

/// The smiley of desktops and the web, always over the app: it pulses and
/// twinkles, the tester drags it anywhere in the window, and a click opens
/// the feedback. Away from its corner, a badge at its bottom right, which
/// moves with it, puts it back.
class FeedbackSmiley extends StatefulWidget {
  const new({
    required this.texts,
    required this.onOpen,
    this.at = corner,
    this.onMoved,
    super.key,
  });

  final SmileyfaceFeedbackTexts texts;

  final VoidCallback onOpen;

  /// Where the smiley starts, from 0 to 1 of the room it has.
  final Offset at;

  /// Called with where the tester put the smiley, or the corner it went back
  /// to.
  final ValueChanged<Offset>? onMoved;

  @override
  State<FeedbackSmiley> createState() => _FeedbackSmileyState();
}

class _FeedbackSmileyState extends State<FeedbackSmiley>
    with SingleTickerProviderStateMixin {
  late final _round = AnimationController(vsync: this, duration: _period);

  /// Where the smiley is, from 0 to 1 of the room it has: where the tester
  /// put it, also when the window changes size, else the bottom right.
  late var _at = widget.at;

  /// Whether the smiley glides back into its corner.
  var _returning = false;

  var _hovered = false;

  /// Whether the keyboard focuses it, which shows it like the pointer on it.
  var _focused = false;

  var _dragging = false;

  /// Where the pointer holds the smiley while it drags it.
  var _grab = Offset.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _round
        ..stop()
        ..value = 0;
    } else if (!_round.isAnimating) {
      _round.repeat();
    }
  }

  @override
  void didUpdateWidget(FeedbackSmiley oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Where the tester put it, once that is known, unless it is in their hand.
    if (widget.at != oldWidget.at && !_dragging) _at = widget.at;
  }

  @override
  void dispose() {
    _round.dispose();
    super.dispose();
  }

  /// Puts the smiley back into its corner, gliding there.
  void _reset() {
    setState(() {
      _returning = !MediaQuery.disableAnimationsOf(context);
      _at = corner;
    });
    widget.onMoved?.call(corner);
  }

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final room = Size(
          max(0, constraints.maxWidth - _size - 2 * _margin),
          max(0, constraints.maxHeight - _size - 2 * _margin),
        );
        final left = _margin + _at.dx * room.width;
        final top = _margin + _at.dy * room.height;
        final onRight = left + _size / 2 > constraints.maxWidth / 2;
        final away = _at != corner;
        final labelGap = 10 + (away && !onRight ? _resetOverhang : 0);

        /// Puts the smiley under the pointer at [global], held where it
        /// was grabbed.
        void move(Offset global) {
          final box = context.findRenderObject()! as RenderBox;
          final to = box.globalToLocal(global) - _grab;
          setState(
            () => _at = Offset(
              room.width == 0
                  ? 0
                  : ((to.dx - _margin) / room.width).clamp(0, 1),
              room.height == 0
                  ? 0
                  : ((to.dy - _margin) / room.height).clamp(0, 1),
            ),
          );
        }

        return Stack(
          children: [
            Positioned(
              top: top + _size / 2 - 15,
              left: onRight ? null : left + _size + labelGap,
              right: onRight ? constraints.maxWidth - left + labelGap : null,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: (_hovered || _focused) && !_dragging ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: _Label(text: widget.texts.title, palette: palette),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: _returning
                  ? const Duration(milliseconds: 360)
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              // Only the glide back ends: a move without one ends within
              // the build that made it.
              onEnd: _returning
                  ? () => setState(() => _returning = false)
                  : null,
              left: left,
              top: top,
              width: _size,
              height: _size,
              child: Semantics(
                container: true,
                button: true,
                label: widget.texts.open,
                child: FocusableActionDetector(
                  mouseCursor: _dragging
                      ? SystemMouseCursors.grabbing
                      : SystemMouseCursors.click,
                  onShowFocusHighlight: (focused) =>
                      setState(() => _focused = focused),
                  actions: {
                    ActivateIntent: CallbackAction<ActivateIntent>(
                      onInvoke: (_) {
                        widget.onOpen();
                        return null;
                      },
                    ),
                  },
                  child: MouseRegion(
                    onEnter: (_) => setState(() => _hovered = true),
                    onExit: (_) => setState(() => _hovered = false),
                    child: GestureDetector(
                      // It follows the pointer from where it was pressed.
                      dragStartBehavior: DragStartBehavior.down,
                      onTap: widget.onOpen,
                      onPanStart: (details) => setState(() {
                        _dragging = true;
                        _grab = details.localPosition;
                      }),
                      onPanUpdate: (details) => move(details.globalPosition),
                      onPanEnd: (_) {
                        setState(() => _dragging = false);
                        widget.onMoved?.call(_at);
                      },
                      onPanCancel: () => setState(() => _dragging = false),
                      child: AnimatedScale(
                        scale: _dragging
                            ? 1.12
                            : _hovered || _focused
                            ? 1.06
                            : 1,
                        duration: const Duration(milliseconds: 150),
                        curve: Curves.easeOutBack,
                        child: AnimatedBuilder(
                          animation: _round,
                          builder: (context, child) => CustomPaint(
                            size: const Size.square(_size),
                            painter: _SmileyPainter(
                              phase: _round.value,
                              palette: palette,
                              lifted: _hovered || _focused || _dragging,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Over the smiley, moving with it.
            if (away)
              Positioned(
                left: left + _size / 2 + _resetOffset - _resetSize / 2,
                top: top + _size / 2 + _resetOffset - _resetSize / 2,
                child: _ResetButton(
                  label: widget.texts.reset,
                  palette: palette,
                  onTap: _reset,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// At the bottom right of the smiley away from its corner: puts it back.
class _ResetButton extends StatelessWidget {
  const new({required this.label, required this.palette, required this.onTap});

  final String label;

  final FeedbackPalette palette;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: _resetSize,
            height: _resetSize,
            decoration: BoxDecoration(
              color: palette.surface,
              shape: BoxShape.circle,
              border: Border.all(color: palette.line),
              boxShadow: [
                BoxShadow(
                  color: palette.shadow,
                  offset: const Offset(0, 2),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Center(
              child: CustomPaint(
                size: const Size.square(12),
                painter: _CornerPainter(palette.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An arrow into the bottom right corner.
class _CornerPainter extends CustomPainter {
  new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 16;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawLine(Offset(4 * s, 4 * s), Offset(11 * s, 11 * s), paint)
      ..drawPath(
        Path()
          ..moveTo(11 * s, 5.5 * s)
          ..lineTo(11 * s, 11 * s)
          ..lineTo(5.5 * s, 11 * s),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(14 * s, 2 * s)
          ..lineTo(14 * s, 14 * s)
          ..lineTo(2 * s, 14 * s),
        paint,
      );
  }

  @override
  bool shouldRepaint(_CornerPainter oldDelegate) => oldDelegate.color != color;
}

class _Label extends StatelessWidget {
  const new({required this.text, required this.palette});

  final String text;

  final FeedbackPalette palette;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.text,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            offset: const Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: textFont,
            color: palette.background,
            fontSize: 13,
            height: 1.2,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}

/// The yellow face with its eyes and smile, at [phase] of a round: a ring
/// that pulses out of it, three sparkles that twinkle one after the other and
/// a blink.
class _SmileyPainter extends CustomPainter {
  new({required this.phase, required this.palette, required this.lifted});

  final double phase;

  final FeedbackPalette palette;

  final bool lifted;

  /// From 0 to 1 and back to 0 while [phase] is from [start] to [end].
  double _swell(double start, double end) {
    if (phase < start || phase > end) return 0;
    return sin((phase - start) / (end - start) * pi);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final ink = palette.onAccent;

    // The pulse.
    for (final start in [0.0, 0.12]) {
      final t = (phase - start) / 0.5;
      if (t <= 0 || t >= 1) continue;
      final eased = Curves.easeOutCubic.transform(t);
      canvas.drawCircle(
        center,
        radius * (1 + 0.6 * eased),
        Paint()
          ..color = palette.accent.withValues(alpha: 0.55 * (1 - t))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - t) + 0.5,
      );
    }

    // The face.
    final face = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas
      ..drawShadow(face, const Color(0xFF000000), lifted ? 10 : 5, false)
      ..drawCircle(center, radius, Paint()..color = palette.accent)
      ..drawCircle(
        center,
        radius - 1,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

    // The eyes, which close for a moment.
    final open = 1 - 0.85 * _swell(0.78, 0.84);
    for (final side in [-1, 1]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center + Offset(side * radius * 0.32, -radius * 0.2),
          width: radius * 0.18,
          height: radius * 0.3 * open,
        ),
        Paint()..color = ink,
      );
    }

    // The smile.
    canvas.drawArc(
      Rect.fromCircle(
        center: center + Offset(0, -radius * 0.05),
        radius: radius * 0.52,
      ),
      0.2 * pi,
      0.6 * pi,
      false,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.12
        ..strokeCap = StrokeCap.round,
    );

    // The sparkles around it.
    for (final (at, size, start) in [
      (Offset(radius * 0.95, -radius * 0.95), radius * 0.36, 0.18),
      (Offset(radius * 1.32, -radius * 0.25), radius * 0.22, 0.3),
      (Offset(-radius * 1.05, -radius * 0.8), radius * 0.26, 0.42),
    ]) {
      final t = _swell(start, start + 0.22);
      if (t == 0) continue;
      _sparkle(canvas, center + at, size * t, t * pi / 6);
    }
  }

  /// A four-pointed star of [size] at [center], turned by [angle].
  void _sparkle(Canvas canvas, Offset center, double size, double angle) {
    final path = Path();
    for (var i = 0; i < 4; i++) {
      final point = Offset.fromDirection(angle + i * pi / 2 - pi / 2, size);
      final next = Offset.fromDirection(
        angle + (i + 1) * pi / 2 - pi / 2,
        size,
      );
      if (i == 0) path.moveTo(center.dx + point.dx, center.dy + point.dy);
      path.quadraticBezierTo(
        center.dx,
        center.dy,
        center.dx + next.dx,
        center.dy + next.dy,
      );
    }
    canvas
      ..drawPath(path..close(), Paint()..color = palette.accent)
      ..drawPath(
        path,
        Paint()
          ..color = palette.onAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_SmileyPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.palette != palette ||
      oldDelegate.lifted != lifted;
}
