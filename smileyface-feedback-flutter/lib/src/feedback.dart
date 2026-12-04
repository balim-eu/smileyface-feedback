import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:smileyface_feedback/src/account.dart';
import 'package:smileyface_feedback/src/dialog.dart';
import 'package:smileyface_feedback/src/intro.dart';
import 'package:smileyface_feedback/src/page.dart';
import 'package:smileyface_feedback/src/palette.dart';
import 'package:smileyface_feedback/src/smiley.dart';
import 'package:smileyface_feedback/src/store.dart';
import 'package:smileyface_feedback/src/texts.dart';

/// The signed-in user the feedback names.
typedef SmileyfaceFeedbackUser = ({String? id, String? email});

/// Lets testers send feedback on what the app shows, from any screen of
/// [child].
///
/// On phones and tablets a shake takes a screenshot of [child], which shrinks
/// from the screen into the feedback page; on desktops and the web a smiley
/// is always over the app, which the tester drags anywhere in the window, and
/// a click on it takes the screenshot into a dialog in the middle of the
/// window, in the browser of a phone or a tablet into the page. The tester
/// draws on the screenshot, writes or dictates what should be different and
/// sends both to [url]. Cancel zooms the screenshot back out into the app.
class SmileyfaceFeedback extends StatefulWidget {
  const new({
    required this.url,
    required this.child,
    this.stage = 'staging',
    this.route,
    this.user,
    this.texts,
    this.shakes,
    this.intro = true,
    this.enableLogin = false,
    super.key,
  });

  /// Where the feedback is posted. Without one, e.g. `Uri()`, the feedback
  /// is there all the same, and sending it fails.
  final Uri url;

  /// The app, below which the feedback finds its navigator.
  final Widget child;

  /// The stage of the app, e.g. staging.
  final String stage;

  /// The route the tester is on, the router's location unless given.
  final String Function()? route;

  /// The signed-in user, if any.
  final SmileyfaceFeedbackUser? Function()? user;

  /// What the feedback says: the texts built in for the app's language,
  /// English, German or Turkish, unless given.
  final SmileyfaceFeedbackTexts? texts;

  /// What opens the feedback too, the accelerometer's shakes on Android and
  /// iOS unless given.
  final Stream<void>? shakes;

  /// Whether the intro shows as the app opens, a dialog in the middle of the
  /// window, once each time it starts, until the tester ticks "Don't show
  /// again": to shake the device on phones and tablets, to click the smiley
  /// on desktops and the web.
  final bool intro;

  /// Whether testers sign in with their account of smileyface, by a code that
  /// the smileyface api of [url]'s origin emails: the feedback shows who
  /// sends it, Sign in and Sign out, and goes with the account's access
  /// token. Without, it shows Anonymous.
  final bool enableLogin;

  /// The intro as if the app just started, for tests: it shows once each time
  /// the app starts.
  @visibleForTesting
  static void resetIntro() => FeedbackStore.resetLaunch();

  @override
  State<SmileyfaceFeedback> createState() => _SmileyfaceFeedbackState();
}

class _SmileyfaceFeedbackState extends State<SmileyfaceFeedback>
    with WidgetsBindingObserver {
  final _boundary = GlobalKey();

  StreamSubscription<void>? _subscription;

  /// Whether the feedback is open, which hides the smiley.
  var _open = false;

  /// What the feedback keeps on the device, once it is loaded: the smiley
  /// waits for it, for where the tester put it, a moment at most, and the
  /// intro, for "Don't show again".
  FeedbackStore? _store;

  /// Whether the smiley shows: once the store is loaded, or after a moment
  /// without it, in its corner.
  var _smiley = false;

  Timer? _storeTimeout;

  /// Whether the intro shows, and whether its "Don't show again" is ticked.
  var _intro = false;

  var _dontShowAgain = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listen();
    _storeTimeout = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _smiley = true);
    });
    unawaited(_load());
  }

  Future<void> _load() async {
    final store = await FeedbackStore.load();
    if (!mounted) return;
    _storeTimeout?.cancel();
    setState(() {
      _store = store;
      _smiley = true;
      if (widget.intro && store.introDue) {
        store.markIntroShown();
        _intro = true;
      }
    });
  }

  /// Takes the intro away, for good when "Don't show again" is ticked.
  void _closeIntro() {
    if (!_intro) return;
    if (_dontShowAgain) _store?.hideIntro();
    setState(() => _intro = false);
  }

  @override
  void didUpdateWidget(SmileyfaceFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shakes != widget.shakes) {
      unawaited(_subscription?.cancel());
      _listen();
    }
  }

  /// The device's language changed: the smiley and the intro take it on.
  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _storeTimeout?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _listen() => _subscription = (widget.shakes ?? _shakes()).listen(
    (_) => unawaited(_openFeedback()),
    onError: (Object _) {},
  );

  Future<void> _openFeedback() async {
    if (_open) return;
    _closeIntro();
    setState(() => _open = true);
    try {
      await _show();
    } finally {
      if (mounted) setState(() => _open = false);
    }
  }

  Future<void> _show() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary = _boundary.currentContext?.findRenderObject();
    if (!mounted || boundary is! RenderRepaintBoundary) return;
    final (navigator, location) = _below(context);
    if (navigator == null) return;
    final route = widget.route?.call() ?? location ?? '';
    final user = widget.user?.call();
    final locale = _locale(navigator.context);
    final texts = _texts(navigator.context);
    final origin = boundary.localToGlobal(Offset.zero) & boundary.size;
    final screenshot = await boundary.toImage(
      pixelRatio: min(View.of(context).devicePixelRatio, 2),
    );
    if (!mounted || !navigator.mounted) {
      screenshot.dispose();
      return;
    }
    final accounts = FeedbackAccounts(url: widget.url, store: _store);
    Future<bool> send(String message, Uint8List png) => _send(
      message: message,
      screenshot: png,
      route: route,
      user: user,
      locale: locale,
      accounts: widget.enableLogin ? accounts : null,
    );
    final account = FeedbackAccountPanel(
      accounts: accounts,
      enabled: widget.enableLogin,
      texts: texts,
    );
    if (_dialog) {
      await navigator.push(
        RawDialogRoute<void>(
          barrierColor: FeedbackPalette.of(navigator.context).barrier,
          barrierLabel: texts.cancel,
          transitionDuration: const Duration(milliseconds: 320),
          transitionBuilder: (context, animation, secondaryAnimation, child) =>
              child,
          pageBuilder: (context, animation, secondaryAnimation) =>
              FeedbackDialog(
                animation: animation,
                screenshot: screenshot,
                origin: origin,
                texts: texts,
                account: account,
                send: send,
              ),
        ),
      );
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    await navigator.push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (context, animation, secondaryAnimation) => FeedbackPage(
          animation: animation,
          screenshot: screenshot,
          origin: origin,
          texts: texts,
          account: account,
          send: send,
        ),
      ),
    );
  }

  Future<bool> _send({
    required String message,
    required Uint8List screenshot,
    required String route,
    required SmileyfaceFeedbackUser? user,
    required Locale locale,
    required FeedbackAccounts? accounts,
  }) async {
    if (!widget.url.hasScheme || widget.url.host.isEmpty) return false;
    try {
      // The account signed in sends it, else the app's user.
      final session = accounts?.session;
      final sender = session == null
          ? user
          : (id: session.account.id, email: session.account.email);
      final info = await PackageInfo.fromPlatform();
      final request = http.MultipartRequest('POST', widget.url)
        ..headers.addAll({
          if (session != null) 'authorization': 'Bearer ${session.token}',
        })
        ..fields.addAll({
          'message': message,
          'appVersion': info.version,
          'buildNumber': info.buildNumber,
          'stage': widget.stage,
          'platform': kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase(),
          'osVersion': kIsWeb ? '' : Platform.operatingSystemVersion,
          'locale': locale.languageCode,
          'route': route,
          'userId': ?sender?.id,
          'email': ?sender?.email,
          'sentAt': DateTime.now().toUtc().toIso8601String(),
        })
        ..files.add(
          http.MultipartFile.fromBytes(
            'screenshot',
            screenshot,
            filename: 'screenshot.png',
          ),
        );
      final response = await request.send();
      await response.stream.drain<void>();
      return response.statusCode >= 200 && response.statusCode < 300;
    } on Exception {
      return false;
    }
  }

  /// The language of the app's UI at [context], else the device's.
  Locale _locale(BuildContext context) =>
      Localizations.maybeLocaleOf(context) ??
      WidgetsBinding.instance.platformDispatcher.locale;

  /// What the feedback says at [context]: the app's texts, else the ones of
  /// its language.
  SmileyfaceFeedbackTexts _texts(BuildContext context) =>
      widget.texts ??
      SmileyfaceFeedbackTexts.forLanguage(_locale(context).languageCode);

  @override
  Widget build(BuildContext context) {
    final app = RepaintBoundary(key: _boundary, child: widget.child);
    final texts = _texts(context);
    final store = _store;

    return Directionality(
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          app,
          if (_desktop && !_open && _smiley)
            FeedbackSmiley(
              texts: texts,
              onOpen: () => unawaited(_openFeedback()),
              at: store?.position ?? corner,
              onMoved: store?.keepPosition,
            ),
          // The intro as the app opens, in the middle of the window over it:
          // to shake phones and tablets, to click the smiley on desktops and
          // the web.
          if (_intro)
            FeedbackIntroLayer(
              onClose: _closeIntro,
              intro: FeedbackIntro(
                title: _desktop ? texts.smileyTitle : texts.shakeTitle,
                body: _desktop ? texts.smileyBody : texts.shakeBody,
                dontShowAgain: texts.dontShowAgain,
                gotIt: texts.gotIt,
                checked: _dontShowAgain,
                onChecked: (checked) =>
                    setState(() => _dontShowAgain = checked),
                onGotIt: _closeIntro,
                picture: _desktop ? IntroPicture.smiley : IntroPicture.shake,
              ),
            ),
        ],
      ),
    );
  }
}

/// Whether the app runs in a browser: kIsWeb, which tests set to try the web
/// on a phone.
@visibleForTesting
bool feedbackOnWeb = kIsWeb;

/// Whether the app runs on a desktop or the web, which have the smiley,
/// rather than on a phone or a tablet, which are shaken.
bool get _desktop => feedbackOnWeb || _dialog;

/// Whether the feedback is the dialog of desktops, also in their browsers,
/// rather than the page of phones and tablets, also in theirs, which is made
/// for their screens, their touch and their keyboards.
bool get _dialog => switch (defaultTargetPlatform) {
  TargetPlatform.android ||
  TargetPlatform.iOS ||
  TargetPlatform.fuchsia => false,
  TargetPlatform.macOS ||
  TargetPlatform.windows ||
  TargetPlatform.linux => true,
};

/// Shakes of the device, at most one a second, on phones and tablets.
Stream<void> _shakes() {
  if (_desktop) return const Stream.empty();
  DateTime? last;
  return accelerometerEventStream().where((event) {
    final force =
        sqrt(event.x * event.x + event.y * event.y + event.z * event.z) /
        9.80665;
    final previous = last;
    if (force < 2.7 ||
        (previous != null &&
            event.timestamp.difference(previous) <
                const Duration(seconds: 1))) {
      return false;
    }
    last = event.timestamp;
    return true;
  });
}

/// The first navigator below [context], which shows the feedback, and the
/// location of the router above it.
(NavigatorState?, String?) _below(BuildContext context) {
  NavigatorState? navigator;
  String? location;
  void visit(Element element) {
    if (navigator != null) return;
    switch (element) {
      case StatefulElement(:final NavigatorState state):
        navigator = state;
        return;
      case Element(widget: Router(:final routeInformationProvider?)):
        location ??= '${routeInformationProvider.value.uri}';
    }
    element.visitChildren(visit);
  }

  context.visitChildElements(visit);
  return (
    navigator ?? Navigator.maybeOf(context, rootNavigator: true),
    location ??
        Router.maybeOf(context)?.routeInformationProvider?.value.uri.toString(),
  );
}
