import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:smileyface_feedback/src/controls.dart';
import 'package:smileyface_feedback/src/palette.dart';
import 'package:smileyface_feedback/src/session.dart';
import 'package:smileyface_feedback/src/texts.dart';

/// The width from which the message goes beside the screenshot.
const _wide = 760.0;

/// The width of the message beside the screenshot, which is as high as the
/// screenshot there, and the gap between them.
const _composerWidth = 340.0;
const _columnGap = 24.0;

/// The height of the inks and Undo under the screenshot, and the gap above
/// them.
const _toolsHeight = 46.0;
const _toolsGap = 14.0;

/// The feedback of desktops and the web, a dialog in the middle of the
/// window: the screenshot zooms from the window into it to be drawn on,
/// beside or under the message, with Cancel and Send at the bottom. Escape
/// and a click beside it close it, Cmd or Ctrl with Enter sends.
class FeedbackDialog extends StatefulWidget {
  const new({
    required this.animation,
    required this.screenshot,
    required this.origin,
    required this.texts,
    required this.account,
    required this.send,
    super.key,
  });

  final Animation<double> animation;

  final ui.Image screenshot;

  /// Where the app was in the window, which the screenshot zooms from.
  final Rect origin;

  final SmileyfaceFeedbackTexts texts;

  /// Who sends it, above the message: the account signed in, else Anonymous.
  final Widget account;

  final FeedbackSend send;

  @override
  State<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<FeedbackDialog> {
  final _frame = GlobalKey();

  late final _session = FeedbackSession(
    screenshot: widget.screenshot,
    send: widget.send,
  );

  late final _entrance = widget.animation.drive(
    CurveTween(curve: Curves.easeOutCubic),
  );

  late final _rise = _entrance.drive(
    Tween(begin: const Offset(0, 0.04), end: Offset.zero),
  );

  @override
  void initState() {
    super.initState();
    _session.addListener(_changed);
    // The message is what the tester starts with.
    widget.animation.addStatusListener(_focus);
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_focus);
    _session.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _focus(AnimationStatus status) {
    if (status.isCompleted) _session.focus.requestFocus();
  }

  Future<void> _send() async {
    if (!await _session.send() || !mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final session = _session;
    final texts = widget.texts;
    final mac =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;

    Widget fade(Widget child) => FadeTransition(
      opacity: _entrance,
      child: SlideTransition(position: _rise, child: child),
    );

    final screenshot = FeedbackScreenshot(
      frame: _frame,
      session: session,
      origin: widget.origin,
      entrance: _entrance,
      hint: texts.hint,
    );
    final tools = fade(FeedbackTools(texts: texts, session: session));

    return PopScope(
      canPop: !session.sending,
      child: CallbackShortcuts(
        bindings: {
          SingleActivator(
            LogicalKeyboardKey.enter,
            meta: mac,
            control: !mac,
          ): () {
            if (session.canSend) unawaited(_send());
          },
        },
        child: DefaultTextStyle(
          style: TextStyle(
            fontFamily: textFont,
            color: palette.text,
            fontSize: 15,
            height: 1.35,
            leadingDistribution: TextLeadingDistribution.even,
            fontWeight: FontWeight.w400,
            decoration: TextDecoration.none,
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1080,
                    maxHeight: 760,
                  ),
                  child: AnimatedBuilder(
                    animation: _entrance,
                    builder: (context, child) => DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.surface.withValues(
                          alpha: _entrance.value,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: palette.line.withValues(
                            alpha: _entrance.value,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: palette.shadow.withValues(
                              alpha: palette.shadow.a * _entrance.value,
                            ),
                            offset: const Offset(0, 12),
                            blurRadius: 40,
                          ),
                        ],
                      ),
                      child: child,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          fade(
                            _Header(
                              texts: texts,
                              onClose: session.sending
                                  ? null
                                  : () => Navigator.maybePop(context),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // As high as the screenshot needs, up to the window.
                          Flexible(
                            child: LayoutBuilder(
                              builder: (context, constraints) =>
                                  constraints.maxWidth >= _wide
                                  ? _wideBody(
                                      constraints,
                                      session.screenshot,
                                      screenshot,
                                      tools,
                                      fade(
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            widget.account,
                                            const SizedBox(height: 12),
                                            Expanded(
                                              child: FeedbackComposer(
                                                texts: texts,
                                                session: session,
                                                expand: true,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        // As wide as its height leaves it.
                                        Flexible(
                                          child: Center(
                                            heightFactor: 1,
                                            child: screenshot,
                                          ),
                                        ),
                                        const SizedBox(height: _toolsGap),
                                        Center(child: tools),
                                        const SizedBox(height: 14),
                                        fade(widget.account),
                                        const SizedBox(height: 12),
                                        fade(
                                          FeedbackComposer(
                                            texts: texts,
                                            session: session,
                                            minLines: 3,
                                            maxLines: 6,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          fade(
                            _Footer(
                              texts: texts,
                              sending: session.sending,
                              mac: mac,
                              onCancel: session.sending
                                  ? null
                                  : () => Navigator.maybePop(context),
                              onSend: session.canSend ? _send : null,
                            ),
                          ),
                        ],
                      ),
                    ),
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

/// The screenshot as big as fits beside the message, the inks under it, and
/// the message as high as the screenshot, at least high enough for a few
/// lines.
Widget _wideBody(
  BoxConstraints constraints,
  ui.Image shot,
  Widget screenshot,
  Widget tools,
  Widget composer,
) {
  final room = Size(
    constraints.maxWidth - _columnGap - _composerWidth,
    constraints.maxHeight - _toolsGap - _toolsHeight,
  );
  final ratio = shot.width / shot.height;
  final width = max<double>(0, min(room.width, room.height * ratio));
  final height = width / ratio;

  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SizedBox(width: width, height: height, child: screenshot),
            ),
            const SizedBox(height: _toolsGap),
            tools,
          ],
        ),
      ),
      const SizedBox(width: _columnGap),
      SizedBox(
        width: _composerWidth,
        height: max(200, height),
        child: composer,
      ),
    ],
  );
}

class _Header extends StatelessWidget {
  const new({required this.texts, required this.onClose});

  final SmileyfaceFeedbackTexts texts;

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            texts.title,
            style: const TextStyle(
              fontFamily: headingFont,
              fontSize: 24,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Semantics(
          container: true,
          button: true,
          enabled: onClose != null,
          label: texts.close,
          child: MouseRegion(
            cursor: onClose == null
                ? MouseCursor.defer
                : SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: SizedBox.square(
                dimension: 40,
                child: Center(
                  child: CustomPaint(
                    size: const Size.square(14),
                    painter: _CrossPainter(palette.muted),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CrossPainter extends CustomPainter {
  new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(Offset.zero, Offset(size.width, size.height), paint)
      ..drawLine(Offset(size.width, 0), Offset(0, size.height), paint);
  }

  @override
  bool shouldRepaint(_CrossPainter oldDelegate) => oldDelegate.color != color;
}

class _Footer extends StatelessWidget {
  const new({
    required this.texts,
    required this.sending,
    required this.mac,
    required this.onCancel,
    required this.onSend,
  });

  final SmileyfaceFeedbackTexts texts;

  final bool sending;

  final bool mac;

  final VoidCallback? onCancel;

  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Keys(keys: mac ? const ['⌘', 'Return'] : const ['Ctrl', 'Enter']),
        const Spacer(),
        FeedbackTextButton(label: texts.cancel, onPressed: onCancel),
        const SizedBox(width: 4),
        FeedbackSendButton(
          label: sending ? texts.sending : texts.send,
          onPressed: onSend,
        ),
      ],
    );
  }
}

/// The keys that send, as keycaps.
class _Keys extends StatelessWidget {
  const new({required this.keys});

  final List<String> keys;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);

    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          for (final key in keys)
            Container(
              constraints: const BoxConstraints(minWidth: 26),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: palette.line),
              ),
              child: Text(
                key,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
