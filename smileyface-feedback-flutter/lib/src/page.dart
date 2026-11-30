import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:smileyface_feedback/src/controls.dart';
import 'package:smileyface_feedback/src/palette.dart';
import 'package:smileyface_feedback/src/session.dart';
import 'package:smileyface_feedback/src/texts.dart';

const _duration = Duration(milliseconds: 250);

/// The feedback of phones and tablets, a page over the app: the screenshot
/// shrinks from the screen into it to be drawn on, under a header with
/// Cancel and Send and over the inks and the message.
class FeedbackPage extends StatefulWidget {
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

  /// Where the app was on the screen, which the screenshot zooms from.
  final Rect origin;

  final SmileyfaceFeedbackTexts texts;

  /// Who sends it, above the message: the account signed in, else Anonymous.
  final Widget account;

  final FeedbackSend send;

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  final _frame = GlobalKey();

  late final _session = FeedbackSession(
    screenshot: widget.screenshot,
    send: widget.send,
  );

  late final _entrance = widget.animation.drive(
    CurveTween(curve: Curves.easeOutCubic),
  );

  late final _header = _entrance.drive(
    Tween(begin: const Offset(0, -1), end: Offset.zero),
  );

  late final _footer = _entrance.drive(
    Tween(begin: const Offset(0, 1), end: Offset.zero),
  );

  @override
  void initState() {
    super.initState();
    _session.addListener(_changed);
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  Future<void> _send() async {
    if (!await _session.send() || !mounted) return;
    unawaited(HapticFeedback.lightImpact());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final session = _session;
    final typing =
        session.focus.hasFocus && MediaQuery.viewInsetsOf(context).bottom > 0;

    return PopScope(
      canPop: !session.sending,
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
        child: AnimatedBuilder(
          animation: _entrance,
          builder: (context, child) => ColoredBox(
            color: palette.background.withValues(alpha: _entrance.value),
            child: child,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SlideTransition(
                position: _header,
                child: SafeArea(
                  bottom: false,
                  child: _Header(
                    texts: widget.texts,
                    sending: session.sending,
                    onSend: session.canSend ? _send : null,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                  child: Center(
                    child: FeedbackScreenshot(
                      frame: _frame,
                      session: session,
                      origin: widget.origin,
                      entrance: _entrance,
                      hint: typing ? null : widget.texts.hint,
                    ),
                  ),
                ),
              ),
              SlideTransition(
                position: _footer,
                child: _Footer(
                  texts: widget.texts,
                  account: widget.account,
                  session: session,
                  typing: typing,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const new({required this.texts, required this.sending, required this.onSend});

  final SmileyfaceFeedbackTexts texts;

  final bool sending;

  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: NavigationToolbar(
        middleSpacing: 8,
        // The toolbar gives the leading widget its height.
        leading: Center(
          widthFactor: 1,
          child: FeedbackTextButton(
            label: texts.cancel,
            onPressed: sending ? null : () => Navigator.maybePop(context),
          ),
        ),
        middle: Text(
          texts.title,
          style: const TextStyle(
            fontFamily: headingFont,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        trailing: FeedbackSendButton(
          label: sending ? texts.sending : texts.send,
          onPressed: onSend,
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const new({
    required this.texts,
    required this.account,
    required this.session,
    required this.typing,
  });

  final SmileyfaceFeedbackTexts texts;

  final Widget account;

  final FeedbackSession session;

  final bool typing;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final bottom = max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRect(
          child: AnimatedAlign(
            alignment: Alignment.topCenter,
            heightFactor: typing ? 0 : 1,
            duration: _duration,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: typing ? 0 : 1,
              duration: _duration,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Center(
                  child: FeedbackTools(texts: texts, session: session),
                ),
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: palette.line)),
            boxShadow: [
              BoxShadow(
                color: palette.shadow,
                offset: const Offset(0, -4),
                blurRadius: 20,
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                account,
                const SizedBox(height: 10),
                FeedbackComposer(texts: texts, session: session),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
