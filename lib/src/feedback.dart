import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:smileyface_feedback/src/page.dart';
import 'package:smileyface_feedback/src/texts.dart';

/// The signed-in user the feedback names.
typedef SmileyfaceFeedbackUser = ({String? id, String? email});

/// Lets testers send feedback on what the app shows, from any screen of
/// [child].
///
/// A shake takes a screenshot of [child], which shrinks from the screen into
/// the feedback page; the tester draws on it, writes or dictates what should
/// be different and sends both to [url]. Cancel or back zooms the screenshot
/// back out into the app.
class SmileyfaceFeedback extends StatefulWidget {
  const new({
    required this.url,
    required this.child,
    this.stage = 'staging',
    this.route,
    this.user,
    this.texts = const SmileyfaceFeedbackTexts(),
    this.shakes,
    super.key,
  });

  /// Where the feedback is posted.
  final Uri url;

  /// The app, below which the feedback finds its navigator.
  final Widget child;

  /// The stage of the app, e.g. staging.
  final String stage;

  /// The route the tester is on, the router's location unless given.
  final String Function()? route;

  /// The signed-in user, if any.
  final SmileyfaceFeedbackUser? Function()? user;

  /// What the feedback says.
  final SmileyfaceFeedbackTexts texts;

  /// What opens the feedback, the accelerometer's shakes on Android, iOS and
  /// the web unless given.
  final Stream<void>? shakes;

  @override
  State<SmileyfaceFeedback> createState() => _SmileyfaceFeedbackState();
}

class _SmileyfaceFeedbackState extends State<SmileyfaceFeedback> {
  final _boundary = GlobalKey();

  StreamSubscription<void>? _subscription;

  var _open = false;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(SmileyfaceFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shakes != widget.shakes) {
      unawaited(_subscription?.cancel());
      _listen();
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _listen() => _subscription = (widget.shakes ?? _shakes()).listen(
    (_) => unawaited(_openFeedback()),
    onError: (Object _) {},
  );

  Future<void> _openFeedback() async {
    if (_open) return;
    _open = true;
    try {
      await _show();
    } finally {
      _open = false;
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
    final locale =
        Localizations.maybeLocaleOf(navigator.context) ??
        ui.PlatformDispatcher.instance.locale;
    final origin = boundary.localToGlobal(Offset.zero) & boundary.size;
    final screenshot = await boundary.toImage(
      pixelRatio: min(View.of(context).devicePixelRatio, 2),
    );
    if (!mounted || !navigator.mounted) {
      screenshot.dispose();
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
          texts: widget.texts,
          send: (message, png) => _send(
            message: message,
            screenshot: png,
            route: route,
            user: user,
            locale: locale,
          ),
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
  }) async {
    try {
      final info = await PackageInfo.fromPlatform();
      final request = http.MultipartRequest('POST', widget.url)
        ..fields.addAll({
          'message': message,
          'appVersion': info.version,
          'buildNumber': info.buildNumber,
          'stage': widget.stage,
          'platform': kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase(),
          'osVersion': kIsWeb ? '' : Platform.operatingSystemVersion,
          'locale': locale.languageCode,
          'route': route,
          'userId': ?user?.id,
          'email': ?user?.email,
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

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(key: _boundary, child: widget.child);
}

/// Shakes of the device, at most one a second, on Android, iOS and the web.
Stream<void> _shakes() {
  if (!kIsWeb &&
      defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    return const Stream.empty();
  }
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
