import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:smileyface_feedback/src/controls.dart';
import 'package:smileyface_feedback/src/palette.dart';
import 'package:smileyface_feedback/src/store.dart';
import 'package:smileyface_feedback/src/texts.dart';

/// An account of smileyface, signed in to the feedback with `enableLogin`.
@immutable
class SmileyfaceAccount {
  const new({
    required this.id,
    required this.email,
    required this.name,
    this.avatarUrl,
  });

  final String id;

  final String email;

  /// The name of its profile, empty when it has none.
  final String name;

  /// Its picture of Google or Apple, when it signed up with one.
  final String? avatarUrl;

  /// The name it shows: its name, else its email.
  String get shownName => name.trim().isEmpty ? email : name.trim();

  @override
  bool operator ==(Object other) =>
      other is SmileyfaceAccount &&
      other.id == id &&
      other.email == email &&
      other.name == name &&
      other.avatarUrl == avatarUrl;

  @override
  int get hashCode => Object.hash(id, email, name, avatarUrl);
}

/// A signed-in account: its feedback token until [expiresAt], which names it
/// in the feedback of this one project only, no session of smileyface.
@immutable
class AccountSession {
  const new({
    required this.token,
    required this.expiresAt,
    required this.account,
  });

  /// The session of the JSON of the smileyface api, or kept on the device;
  /// null for anything else, e.g. a session of smileyface kept by an earlier
  /// build, with its access and refresh tokens.
  static AccountSession? fromJson(Object? json) {
    if (json case {
      'token': final String token,
      'expiresAt': final String expiresAt,
      'account':
          {'id': final String id, 'email': final String email} &&
          final Map<String, Object?> account,
    }) {
      final at = DateTime.tryParse(expiresAt);
      if (at == null) return null;
      final avatarUrl = account['avatarUrl'];
      return AccountSession(
        token: token,
        expiresAt: at,
        account: SmileyfaceAccount(
          id: id,
          email: email,
          name: switch (account['name']) {
            final String name => name,
            _ => '',
          },
          avatarUrl: avatarUrl is String && avatarUrl.startsWith('https://')
              ? avatarUrl
              : null,
        ),
      );
    }
    return null;
  }

  /// Opaque: it goes as `Authorization: Bearer`, and is never read.
  final String token;

  final DateTime expiresAt;

  final SmileyfaceAccount account;

  Map<String, Object?> toJson() => {
    'token': token,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'account': {
      'id': account.id,
      'email': account.email,
      'name': account.name,
      'avatarUrl': account.avatarUrl,
    },
  };
}

/// Why signing in did not go on: no account has the email, the code is wrong
/// or old, the account isn't part of the project, there were too many tries,
/// or anything else.
enum SignInError { noAccount, wrongCode, notMember, tooMany, failed }

/// Signing in to the feedback with an account of smileyface, at the feedback
/// [url] of the smileyface api, which answers its /code and /session, the
/// query kept, with a feedback token of this project for 30 days; the token
/// is kept in [store]. Nothing renews it: once it ended, the tester signs in
/// again.
class FeedbackAccounts {
  new({required this.url, required this.store});

  final Uri url;

  final FeedbackStore? store;

  /// The session kept while its token lasts: once it ended, it is forgotten,
  /// signed out, without asking the api.
  AccountSession? get session {
    final session = store?.account;
    if (session == null || session.expiresAt.isAfter(DateTime.now())) {
      return session;
    }
    signOut();
    return null;
  }

  /// Emails [email] the code of six digits to sign in with; null once it
  /// went out, else why not.
  Future<SignInError?> sendCode(String email) async {
    final response = await _post('code', {'email': email});
    if (response != null && _ok(response.statusCode)) return null;
    return switch (response?.statusCode) {
      404 => SignInError.noAccount,
      429 => SignInError.tooMany,
      _ => SignInError.failed,
    };
  }

  /// Signs [email] in with [code], which it was emailed, and keeps the
  /// session: the session, else why not.
  Future<(AccountSession?, SignInError?)> signIn(
    String email,
    String code,
  ) async {
    final response = await _post('session', {'email': email, 'code': code});
    final error = switch ((response?.statusCode, _error(response))) {
      (400 || 401, _) => SignInError.wrongCode,
      (403, 'not_member') => SignInError.notMember,
      (429, _) => SignInError.tooMany,
      _ => null,
    };
    if (error != null) return (null, error);
    final session = response != null && _ok(response.statusCode)
        ? AccountSession.fromJson(_json(response.body))
        : null;
    if (session == null) return (null, SignInError.failed);
    store?.keepAccount(session);
    return (session, null);
  }

  /// Forgets the session.
  void signOut() => store?.keepAccount(null);

  /// The feedback url with [step] after its path, its query kept, e.g.
  /// `…/feedback/code?token=…`; null without a feedback url.
  Uri? _at(String step) {
    if (!url.hasScheme || url.host.isEmpty) return null;
    final path = url.path.replaceFirst(RegExp(r'/+$'), '');
    return url.replace(path: '$path/$step');
  }

  Future<http.Response?> _post(String step, Map<String, String> body) async {
    final at = _at(step);
    if (at == null) return null;
    try {
      return await http.post(
        at,
        headers: const {'content-type': 'application/json'},
        body: jsonEncode(body),
      );
    } on Exception {
      return null;
    }
  }

  static bool _ok(int status) => status >= 200 && status < 300;

  /// The `error` the api answered with, e.g. `not_member`.
  static String? _error(http.Response? response) =>
      switch (response == null ? null : _json(response.body)) {
        {'error': final String error} => error,
        _ => null,
      };

  static Object? _json(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }
}

/// Who sends the feedback, above the message: the account signed in, with its
/// picture and name, else Anonymous. With [enabled], `enableLogin`, Sign in
/// opens the sign-in in its place, the email, then the code that was emailed,
/// and Sign out forgets the account; without, it stays Anonymous.
class FeedbackAccountPanel extends StatefulWidget {
  const new({
    required this.accounts,
    required this.enabled,
    required this.texts,
    super.key,
  });

  final FeedbackAccounts accounts;

  final bool enabled;

  final SmileyfaceFeedbackTexts texts;

  @override
  State<FeedbackAccountPanel> createState() => _FeedbackAccountPanelState();
}

enum _Step { idle, email, code }

class _FeedbackAccountPanelState extends State<FeedbackAccountPanel> {
  late var _session = widget.enabled ? widget.accounts.session : null;

  var _step = _Step.idle;

  var _busy = false;

  SignInError? _error;

  var _email = '';

  final _input = TextEditingController();

  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _valid => switch (_step) {
    _Step.email => RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(_input.text.trim()),
    _Step.code => RegExp(r'^\d{6}$').hasMatch(_input.text.trim()),
    _Step.idle => false,
  };

  void _open() => setState(() {
    _step = _Step.email;
    _error = null;
    _input.text = _email;
    _focus.requestFocus();
  });

  void _close() => setState(() {
    _step = _Step.idle;
    _error = null;
  });

  void _signOut() {
    widget.accounts.signOut();
    setState(() => _session = null);
  }

  Future<void> _submit() async {
    if (_busy || !_valid) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    if (_step == _Step.email) {
      _email = _input.text.trim();
      final error = await widget.accounts.sendCode(_email);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error;
        if (error == null) {
          _step = _Step.code;
          _input.clear();
          _focus.requestFocus();
        }
      });
      return;
    }
    final (session, error) = await widget.accounts.signIn(
      _email,
      _input.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      if (session != null) {
        _session = session;
        _step = _Step.idle;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final texts = widget.texts;
    if (_step == _Step.idle) {
      final account = _session?.account;
      return SizedBox(
        height: 36,
        child: Row(
          spacing: 10,
          children: [
            FeedbackAvatar(account: account),
            Expanded(
              child: Text(
                account?.shownName ?? texts.anonymous,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (widget.enabled)
              FeedbackTextButton(
                label: account == null ? texts.signIn : texts.signOut,
                onPressed: account == null ? _open : _signOut,
              ),
          ],
        ),
      );
    }
    final emailStep = _step == _Step.email;
    final error = switch (_error) {
      SignInError.noAccount => texts.noAccount,
      SignInError.wrongCode => texts.wrongCode,
      SignInError.notMember => texts.notMember,
      SignInError.tooMany => texts.tooMany,
      SignInError.failed => texts.signInFailed,
      null => null,
    };
    final style = DefaultTextStyle.of(context).style
        .copyWith(color: palette.text, fontSize: 16, height: 1.35);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          emailStep ? texts.signInTitle : texts.codeSent,
          style: TextStyle(
            color: palette.text,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        Semantics(
          textField: true,
          label: emailStep ? texts.email : texts.code,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _focus.requestFocus,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _focus.hasFocus ? palette.focus : palette.line,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _focus.hasFocus
                        ? palette.focusRing
                        : palette.focusRing.withAlpha(0),
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  if (_input.text.isEmpty)
                    IgnorePointer(
                      child: Text(
                        emailStep ? texts.email : texts.code,
                        style: style.copyWith(color: palette.muted),
                      ),
                    ),
                  EditableText(
                    key: ValueKey(_step),
                    controller: _input,
                    focusNode: _focus,
                    readOnly: _busy,
                    style: style,
                    cursorColor: palette.text,
                    backgroundCursorColor: palette.muted,
                    selectionColor: palette.accent.withValues(alpha: 0.45),
                    keyboardType: emailStep
                        ? TextInputType.emailAddress
                        : TextInputType.number,
                    autofillHints: [
                      if (emailStep)
                        AutofillHints.email
                      else
                        AutofillHints.oneTimeCode,
                    ],
                    inputFormatters: [
                      if (!emailStep) ...[
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                    ],
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => unawaited(_submit()),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: TextStyle(
                color: palette.error,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: 4,
          children: [
            FeedbackTextButton(
              label: texts.cancel,
              onPressed: _busy ? null : _close,
            ),
            _GoButton(
              label: emailStep ? texts.sendCode : texts.signIn,
              onPressed: _busy || !_valid ? null : () => unawaited(_submit()),
            ),
          ],
        ),
      ],
    );
  }
}

/// The picture of [account], else its initials on yellow; a person for
/// Anonymous.
class FeedbackAvatar extends StatelessWidget {
  const new({required this.account, super.key});

  final SmileyfaceAccount? account;

  @override
  Widget build(BuildContext context) {
    final palette = FeedbackPalette.of(context);
    final account = this.account;
    final url = account?.avatarUrl;

    return ExcludeSemantics(
      child: Container(
        width: 28,
        height: 28,
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: account == null ? palette.line : palette.accent,
        ),
        child: account == null
            ? CustomPaint(
                size: const Size.square(18),
                painter: _PersonPainter(palette.muted),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: Text(
                      initialsOf(account.shownName),
                      style: TextStyle(
                        color: palette.onAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ),
                  if (url != null)
                    Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Up to two letters of [name], for an account without a picture.
String initialsOf(String name) {
  final words = name
      .split(RegExp(r'[\s@._-]+'))
      .where((word) => word.isNotEmpty)
      .take(2);
  final initials = words.map((word) => word.characters.first.toUpperCase());
  return initials.isEmpty ? '?' : initials.join();
}

/// Sends the code or signs in: a pill in ink, faded while it can't be
/// pressed.
class _GoButton extends StatelessWidget {
  const new({required this.label, required this.onPressed});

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
          child: Opacity(
            opacity: onPressed == null ? 0.45 : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: palette.text,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: palette.background,
                  fontSize: 14,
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

/// A person: a head and shoulders.
class _PersonPainter extends CustomPainter {
  new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 20;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawCircle(Offset(10 * s, 7 * s), 3.5 * s, paint)
      ..drawPath(
        Path()
          ..moveTo(3.5 * s, 17.5 * s)
          ..cubicTo(4.3 * s, 14.5 * s, 6.9 * s, 12.7 * s, 10 * s, 12.7 * s)
          ..cubicTo(13.1 * s, 12.7 * s, 15.7 * s, 14.5 * s, 16.5 * s, 17.5 * s),
        paint,
      );
  }

  @override
  bool shouldRepaint(_PersonPainter oldDelegate) => oldDelegate.color != color;
}
