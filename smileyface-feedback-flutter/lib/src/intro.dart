import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:smileyface_feedback/src/controls.dart';
import 'package:smileyface_feedback/src/palette.dart';

/// The intro as the app opens, a dialog in the middle of the window over the
/// dimmed app: [intro]. A tap beside it and Escape take it away,
/// like Got it.
class FeedbackIntroLayer extends StatefulWidget {
  const new({required this.intro, required this.onClose, super.key});

  final Widget intro;

  final VoidCallback onClose;

  @override
  State<FeedbackIntroLayer> createState() => _FeedbackIntroLayerState();
}

class _FeedbackIntroLayerState extends State<FeedbackIntroLayer> {
  /// The keyboard's focus while the intro shows, for Escape.
  final _focus = FocusNode(debugLabel: 'smileyface-feedback intro');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final onClose = widget.onClose;

    return Focus(
      focusNode: _focus,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent ||
            event.logicalKey != LogicalKeyboardKey.escape) {
          return KeyEventResult.ignored;
        }
        onClose();
        return KeyEventResult.handled;
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: ColoredBox(
                color: palette.barrier.withValues(alpha: palette.barrier.a * t),
              ),
            ),
            Center(
              child: Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, 8 * (1 - t)),
                  child: child,
                ),
              ),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: widget.intro,
            ),
          ),
        ),
      ),
    );
  }
}

/// What the intro shows beside its title: a phone that shakes, or the smiley.
enum IntroPicture { shake, smiley }

/// The intro: what to do for feedback, a checkbox that keeps it away from
/// then on, and Got it. On phones and tablets it says to shake the device,
/// with a phone that shakes; on desktops and the web to click the smiley.
class FeedbackIntro extends StatelessWidget {
  const new({
    required this.title,
    required this.body,
    required this.dontShowAgain,
    required this.gotIt,
    required this.checked,
    required this.onChecked,
    required this.onGotIt,
    required this.picture,
    super.key,
  });

  final String title;

  final String body;

  final String dontShowAgain;

  final String gotIt;

  /// Whether "Don't show again" is ticked.
  final bool checked;

  final ValueChanged<bool> onChecked;

  final VoidCallback onGotIt;

  final IntroPicture picture;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.line),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            offset: const Offset(0, 12),
            blurRadius: 40,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 16, 16),
        child: DefaultTextStyle(
          style: TextStyle(
            fontFamily: textFont,
            color: palette.text,
            fontSize: 14,
            height: 1.45,
            decoration: TextDecoration.none,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  switch (picture) {
                    IntroPicture.shake => _ShakingPhone(palette: palette),
                    IntroPicture.smiley => const SizedBox.square(
                      dimension: 44,
                      child: CustomPaint(painter: _SmileyPicture()),
                    ),
                  },
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontFamily: headingFont,
                              fontSize: 17,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(body, style: TextStyle(color: palette.muted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FeedbackCheckbox(
                      label: dontShowAgain,
                      checked: checked,
                      onChanged: onChecked,
                    ),
                  ),
                  FeedbackSendButton(label: gotIt, onPressed: onGotIt),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A box to tick and its label, in the look of smileyface.dev.
class FeedbackCheckbox extends StatelessWidget {
  const new({
    required this.label,
    required this.checked,
    required this.onChanged,
    super.key,
  });

  final String label;

  final bool checked;

  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);

    return Semantics(
      container: true,
      checked: checked,
      label: label,
      excludeSemantics: true,
      onTap: () => onChanged(!checked),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(!checked),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              spacing: 8,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: checked ? palette.text : palette.surface,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: checked ? palette.text : palette.muted,
                      width: 1.5,
                    ),
                  ),
                  child: checked
                      ? CustomPaint(painter: _TickPainter(palette.surface))
                      : null,
                ),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.24, h * 0.52)
        ..lineTo(w * 0.43, h * 0.7)
        ..lineTo(w * 0.76, h * 0.32),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) => oldDelegate.color != color;
}

/// A phone that shakes now and then, the picture of the intro of shaking.
class _ShakingPhone extends StatefulWidget {
  const new({required this.palette});

  final FeedbackPalette palette;

  @override
  State<_ShakingPhone> createState() => _ShakingPhoneState();
}

class _ShakingPhoneState extends State<_ShakingPhone>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shake
        ..stop()
        ..value = 0;
    } else if (!_shake.isAnimating) {
      _shake.repeat();
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: palette.accent, shape: BoxShape.circle),
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) {
          // Three quick shakes in the first third of the round, then still.
          final t = _shake.value * 3;
          final angle = t < 1 ? sin(t * 3 * 2 * pi) * 0.22 * (1 - t) : 0.0;
          return Transform.rotate(angle: angle, child: child);
        },
        child: Center(
          child: CustomPaint(
            size: const Size(16, 24),
            painter: _PhonePainter(palette.onAccent),
          ),
        ),
      ),
    );
  }
}

class _PhonePainter extends CustomPainter {
  new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(4),
        ),
        paint,
      )
      ..drawLine(
        Offset(size.width * 0.38, size.height - 4),
        Offset(size.width * 0.62, size.height - 4),
        paint..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_PhonePainter oldDelegate) => oldDelegate.color != color;
}

/// The smiley as it is over the app, the picture of the intro of desktops and
/// the web.
class _SmileyPicture extends CustomPainter {
  const new();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 48;
    const ink = Color(0xFF141414);
    canvas
      ..drawCircle(
        Offset(24 * s, 24 * s),
        22 * s,
        Paint()..color = const Color(0xFFFFC93C),
      )
      ..drawCircle(
        Offset(24 * s, 24 * s),
        22 * s,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * s,
      );
    for (final x in [16.3, 31.7]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x * s, 19.2 * s),
          width: 4.4 * s,
          height: 7.2 * s,
        ),
        Paint()..color = ink,
      );
    }
    canvas.drawArc(
      Rect.fromCircle(center: Offset(24 * s, 22.8 * s), radius: 12.5 * s),
      0.2 * pi,
      0.6 * pi,
      false,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.9 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SmileyPicture oldDelegate) => false;
}
