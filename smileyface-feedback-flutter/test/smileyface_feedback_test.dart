import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:smileyface_feedback/smileyface_feedback.dart';
import 'package:smileyface_feedback/src/account.dart';
import 'package:smileyface_feedback/src/controls.dart';
import 'package:smileyface_feedback/src/dialog.dart';
import 'package:smileyface_feedback/src/feedback.dart';
import 'package:smileyface_feedback/src/intro.dart';
import 'package:smileyface_feedback/src/page.dart';
import 'package:smileyface_feedback/src/palette.dart';
import 'package:speech_to_text_platform_interface/speech_to_text_platform_interface.dart';

final _url = Uri.parse('https://api.example.com/v1/feedback?token=key');

/// The app with the feedback, without its intro unless [intro]; the store
/// loaded, so the smiley is there.
Future<void> _pumpApp(
  WidgetTester tester,
  Stream<void> shakes, {
  Uri? url,
  bool intro = false,
  bool enableLogin = false,
}) async {
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFFFFC93C),
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
      ),
      builder: (context, child) => SmileyfaceFeedback(
        url: url ?? _url,
        shakes: shakes,
        intro: intro,
        enableLogin: enableLogin,
        route: () => '/collections/42',
        user: () => (id: 'user-1', email: 'tester@example.com'),
        child: child!,
      ),
      home: const Center(child: Text('Home')),
    ),
  );
  await tester.pump();
}

/// The app started anew, e.g. the next time the tester opens it.
Future<void> _restart(
  WidgetTester tester,
  Stream<void> shakes, {
  bool intro = false,
}) async {
  await tester.pumpWidget(const SizedBox());
  await _pumpApp(tester, shakes, intro: intro);
}

Future<void> _shake(WidgetTester tester, StreamController<void> shakes) async {
  shakes.add(null);
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pumpAndSettle();
}

Future<void> _send(WidgetTester tester, http.Client client) async {
  await tester.enterText(find.byType(EditableText), ' The button is cut off ');
  await tester.pump();
  await tester.runAsync(
    () => http.runWithClient(() async {
      await tester.tap(find.text('Send'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }, () => client),
  );
  await tester.pumpAndSettle();
}

/// Lets the speech recognition work in real time until [done].
Future<void> _settle(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 40 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

class _Speech extends Fake
    with MockPlatformInterfaceMixin
    implements SpeechToTextPlatform {
  @override
  void Function(String results)? onTextRecognition;

  @override
  void Function(String error)? onError;

  @override
  void Function(String status)? onStatus;

  @override
  void Function(double level)? onSoundLevel;

  @override
  Future<bool> initialize({
    // The platform interface leaves it untyped.
    // ignore: type_annotate_public_apis
    debugLogging = false,
    List<SpeechConfigOption>? options,
  }) async => true;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<List<dynamic>> locales() async => [];

  @override
  Future<bool> listen({
    String? localeId,
    // The platform interface leaves it untyped.
    // ignore: type_annotate_public_apis
    partialResults = true,
    // The platform interface leaves it untyped.
    // ignore: type_annotate_public_apis
    onDevice = false,
    int listenMode = 0,
    // The platform interface leaves it untyped.
    // ignore: type_annotate_public_apis
    sampleRate = 0,
    SpeechListenOptions? options,
  }) async {
    onStatus?.call('listening');
    onTextRecognition?.call(
      jsonEncode({
        'alternates': [
          {'recognizedWords': 'the total is wrong', 'confidence': 0.9},
        ],
        'resultType': 0,
      }),
    );
    return true;
  }

  @override
  Future<void> stop() async => onStatus?.call('notListening');

  @override
  Future<void> cancel() async => onStatus?.call('notListening');
}

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Shop',
      packageName: 'com.example.shop.staging',
      version: '1.4.0',
      buildNumber: '212',
      buildSignature: '',
    );
    SpeechToTextPlatform.instance = _Speech();
    SharedPreferences.setMockInitialValues({});
    SmileyfaceFeedback.resetIntro();
  });

  group('the intro of shaking', () {
    testWidgets('shows as the app starts, once, until it is kept away', (
      tester,
    ) async {
      final shakes = StreamController<void>.broadcast();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream, intro: true);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Shake it'), findsOneWidget);
      expect(find.text("Don't show again"), findsOneWidget);

      await tester.tap(find.text('Got it'));
      await tester.pump();
      expect(find.text('Shake it'), findsNothing);
      await _restart(tester, shakes.stream, intro: true);
      expect(find.text('Shake it'), findsNothing, reason: 'the same launch');

      SmileyfaceFeedback.resetIntro();
      await _restart(tester, shakes.stream, intro: true);
      expect(find.text('Shake it'), findsOneWidget, reason: 'the next launch');
      await tester.tap(find.text("Don't show again"));
      await tester.pump();
      await tester.tap(find.text('Got it'));
      await tester.pump();
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('smileyface-feedback.intro-hidden'), isTrue);

      SmileyfaceFeedback.resetIntro();
      await _restart(tester, shakes.stream, intro: true);
      expect(find.text('Shake it'), findsNothing, reason: 'kept away');
    });

    testWidgets('goes when a shake opens the feedback', (tester) async {
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream, intro: true);
      expect(find.text('Shake it'), findsOneWidget);
      await _shake(tester, shakes);
      expect(find.text('Shake it'), findsNothing);
      expect(find.byType(FeedbackPage), findsOneWidget);
    });
  });

  testWidgets('a shake opens the feedback, Cancel closes it', (tester) async {
    final shakes = StreamController<void>();
    addTearDown(shakes.close);
    await _pumpApp(tester, shakes.stream);

    await _shake(tester, shakes);
    expect(find.byType(FeedbackPage), findsOneWidget);
    expect(find.text('Draw on the screenshot'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackPage), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('Send waits for a message', (tester) async {
    final shakes = StreamController<void>();
    addTearDown(shakes.close);
    await _pumpApp(tester, shakes.stream);
    await _shake(tester, shakes);

    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackPage), findsOneWidget);
  });

  testWidgets('Send posts the feedback to the url and closes the page', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response('', 201);
    });
    final shakes = StreamController<void>();
    addTearDown(shakes.close);
    await _pumpApp(tester, shakes.stream);
    await _shake(tester, shakes);

    await tester.drag(
      find.byType(RawImage),
      const Offset(40, 40),
      warnIfMissed: false,
    );
    await tester.pump();
    await _send(tester, client);

    expect(requests, hasLength(1));
    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url, _url);
    final body = latin1.decode(request.bodyBytes);
    String field(String name) =>
        RegExp('name="$name"\r\n\r\n([^\r]*)\r\n').firstMatch(body)!.group(1)!;
    expect(field('message'), 'The button is cut off');
    expect(field('appVersion'), '1.4.0');
    expect(field('buildNumber'), '212');
    expect(field('stage'), 'staging');
    expect(field('platform'), 'android');
    expect(field('locale'), 'en');
    expect(field('route'), '/collections/42');
    expect(field('userId'), 'user-1');
    expect(field('email'), 'tester@example.com');
    expect(DateTime.parse(field('sentAt')).isUtc, isTrue);
    expect(body, contains('name="screenshot"; filename="screenshot.png"'));
    expect(body, contains('\x89PNG'));
    expect(find.byType(FeedbackPage), findsNothing);
  });

  testWidgets('a failed send keeps the page open and says so', (tester) async {
    final client = MockClient((request) async => http.Response('', 500));
    final shakes = StreamController<void>();
    addTearDown(shakes.close);
    await _pumpApp(tester, shakes.stream);
    await _shake(tester, shakes);

    await _send(tester, client);

    expect(find.byType(FeedbackPage), findsOneWidget);
    expect(find.text('It could not be sent. Try again.'), findsOneWidget);
    expect(find.text('Send'), findsOneWidget);
  });

  testWidgets('without a url it is there all the same, and sending fails', (
    tester,
  ) async {
    var requests = 0;
    final client = MockClient((request) async {
      requests++;
      return http.Response('', 201);
    });
    final shakes = StreamController<void>();
    addTearDown(shakes.close);
    await _pumpApp(tester, shakes.stream, url: Uri());
    await _shake(tester, shakes);
    expect(find.byType(FeedbackPage), findsOneWidget);

    await _send(tester, client);

    expect(requests, 0);
    expect(find.byType(FeedbackPage), findsOneWidget);
    expect(find.text('It could not be sent. Try again.'), findsOneWidget);
  });

  testWidgets('back closes the feedback, but not while it is sending', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    final client = MockClient((request) => response.future);
    final shakes = StreamController<void>();
    addTearDown(shakes.close);
    await _pumpApp(tester, shakes.stream);

    await _shake(tester, shakes);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackPage), findsNothing);

    await _shake(tester, shakes);
    await _send(tester, client);
    expect(find.text('Sending…'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackPage), findsOneWidget);

    response.complete(http.Response('', 201));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackPage), findsNothing);
  });

  testWidgets('dictates the message', (tester) async {
    final shakes = StreamController<void>();
    addTearDown(shakes.close);
    await _pumpApp(tester, shakes.stream);
    await _shake(tester, shakes);

    await tester.enterText(find.byType(EditableText), 'Checkout:');
    final listening = find.text('Listening…');
    await tester.tap(find.bySemanticsLabel('Dictate'));
    await _settle(tester, () => listening.evaluate().isNotEmpty);
    expect(listening, findsOneWidget);
    expect(find.text('Checkout: the total is wrong'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Stop dictating'));
    await _settle(tester, () => listening.evaluate().isEmpty);
    expect(listening, findsNothing);
    expect(find.bySemanticsLabel('Dictate'), findsOneWidget);
  });

  testWidgets("the route is the router's location unless given", (
    tester,
  ) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response('', 201);
    });
    final shakes = StreamController<void>();
    addTearDown(shakes.close);
    await tester.pumpWidget(
      WidgetsApp.router(
        color: const Color(0xFFFFC93C),
        routerConfig: RouterConfig(
          routeInformationProvider: PlatformRouteInformationProvider(
            initialRouteInformation: RouteInformation(
              uri: Uri.parse('/collections/42'),
            ),
          ),
          routeInformationParser: _Parser(),
          routerDelegate: _Delegate(),
        ),
        builder: (context, child) => SmileyfaceFeedback(
          url: _url,
          shakes: shakes.stream,
          intro: false,
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _shake(tester, shakes);
    await _send(tester, client);

    final body = latin1.decode(requests.single.bodyBytes);
    expect(body, contains('name="route"\r\n\r\n/collections/42\r\n'));
    expect(body, isNot(contains('name="userId"')));
  });

  testWidgets('the texts can be translated', (tester) async {
    final shakes = StreamController<void>();
    addTearDown(shakes.close);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFC93C),
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
        ),
        builder: (context, child) => SmileyfaceFeedback(
          url: _url,
          shakes: shakes.stream,
          intro: false,
          texts: const SmileyfaceFeedbackTexts(
            title: 'Rückmeldung',
            cancel: 'Abbrechen',
          ),
          child: child!,
        ),
        home: const SizedBox(),
      ),
    );

    await _shake(tester, shakes);
    expect(find.text('Rückmeldung'), findsOneWidget);
    expect(find.text('Abbrechen'), findsOneWidget);
  });
  group('signing in', () {
    const ada = {
      'token': 'sff1.ada.signature',
      'expiresAt': '2099-01-01T00:00:00.000Z',
      'account': {
        'id': 'ada-id',
        'email': 'ada@example.com',
        'name': 'Ada Lovelace',
        'avatarUrl': null,
      },
    };

    /// The smileyface api of the feedback url, which answers each path with
    /// [answers], and takes the feedback with 201.
    MockClient api(
      List<http.Request> requests,
      Map<String, http.Response Function()> answers,
    ) => MockClient((request) async {
      requests.add(request);
      return answers[request.url.path]?.call() ?? http.Response('', 201);
    });

    Finder input() => find.descendant(
      of: find.byType(FeedbackAccountPanel),
      matching: find.byType(EditableText),
    );

    Future<void> tap(WidgetTester tester, String text, http.Client client) =>
        tester.runAsync(
          () => http.runWithClient(() async {
            await tester.tap(find.text(text).last);
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }, () => client),
        );

    String field(http.Request request, String name) =>
        RegExp('name="$name"\r\n\r\n([^\r]*)\r\n')
            .firstMatch(latin1.decode(request.bodyBytes))!
            .group(1)!;

    testWidgets('shows Anonymous, without signing in unless enableLogin', (
      tester,
    ) async {
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream);
      await _shake(tester, shakes);

      expect(find.text('Anonymous'), findsOneWidget);
      expect(find.text('Sign in'), findsNothing);
    });

    testWidgets('signs in at the feedback url with the code that was '
        'emailed, then sends as the account', (tester) async {
      final requests = <http.Request>[];
      final client = api(requests, {
        '/v1/feedback/code': () => http.Response('', 204),
        '/v1/feedback/session': () => http.Response(jsonEncode(ada), 200),
      });
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream, enableLogin: true);
      await _shake(tester, shakes);

      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in with your smileyface account'), findsOneWidget);
      await tester.enterText(input(), 'ada@example.com');
      await tester.pump();
      await tap(tester, 'Send code', client);
      await tester.pumpAndSettle();
      expect(find.text('Enter the code we emailed you.'), findsOneWidget);
      await tester.enterText(input(), '123456');
      await tester.pump();
      await tap(tester, 'Sign in', client);
      await tester.pumpAndSettle();

      expect(find.text('Ada Lovelace'), findsOneWidget);
      expect(find.text('AL'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(
        requests[0].url,
        Uri.parse('https://api.example.com/v1/feedback/code?token=key'),
      );
      expect(jsonDecode(requests[0].body), {'email': 'ada@example.com'});
      expect(
        requests[1].url,
        Uri.parse('https://api.example.com/v1/feedback/session?token=key'),
      );
      expect(jsonDecode(requests[1].body), {
        'email': 'ada@example.com',
        'code': '123456',
      });

      await _send(tester, client);
      final feedback = requests[2];
      expect(feedback.url, _url);
      expect(feedback.headers['authorization'], 'Bearer sff1.ada.signature');
      expect(field(feedback, 'userId'), 'ada-id');
      expect(field(feedback, 'email'), 'ada@example.com');

      // Signed in the next time too, until it signs out.
      await _shake(tester, shakes);
      expect(find.text('Ada Lovelace'), findsOneWidget);
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Anonymous'), findsOneWidget);
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getString('smileyface-feedback.feedback-token'),
        isNull,
      );
    });

    testWidgets('says when no account has the email, and when the code is '
        'wrong', (tester) async {
      final requests = <http.Request>[];
      var known = false;
      final client = api(requests, {
        '/v1/feedback/code': () => http.Response('', known ? 204 : 404),
        '/v1/feedback/session': () => http.Response('', 401),
      });
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream, enableLogin: true);
      await _shake(tester, shakes);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await tester.enterText(input(), 'nobody@example.com');
      await tester.pump();
      await tap(tester, 'Send code', client);
      await tester.pumpAndSettle();
      expect(
        find.text('There is no smileyface account with this email.'),
        findsOneWidget,
      );

      known = true;
      await tap(tester, 'Send code', client);
      await tester.pumpAndSettle();
      await tester.enterText(input(), '000000');
      await tester.pump();
      await tap(tester, 'Sign in', client);
      await tester.pumpAndSettle();
      expect(find.text('The code is wrong or has expired.'), findsOneWidget);
    });

    testWidgets("says when the account isn't the project's, and after too "
        'many tries', (tester) async {
      final requests = <http.Request>[];
      var tooMany = true;
      final client = api(requests, {
        '/v1/feedback/code': () => http.Response('', tooMany ? 429 : 204),
        '/v1/feedback/session': () =>
            http.Response(jsonEncode({'error': 'not_member'}), 403),
      });
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream, enableLogin: true);
      await _shake(tester, shakes);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await tester.enterText(input(), 'outsider@example.com');
      await tester.pump();
      await tap(tester, 'Send code', client);
      await tester.pumpAndSettle();
      expect(
        find.text('Too many tries. Wait a few minutes, then try again.'),
        findsOneWidget,
      );

      tooMany = false;
      await tap(tester, 'Send code', client);
      await tester.pumpAndSettle();
      await tester.enterText(input(), '123456');
      await tester.pump();
      await tap(tester, 'Sign in', client);
      await tester.pumpAndSettle();
      expect(
        find.text(
          "This account isn't part of this project. Ask the team to add you.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('signs out when the token ended, and sends anonymously, '
        'without renewing it', (tester) async {
      SharedPreferences.setMockInitialValues({
        'smileyface-feedback.feedback-token': jsonEncode({
          ...ada,
          'expiresAt': '2000-01-01T00:00:00.000Z',
        }),
      });
      final requests = <http.Request>[];
      final client = api(requests, {});
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream, enableLogin: true);
      await _shake(tester, shakes);
      expect(find.text('Anonymous'), findsOneWidget);
      await _send(tester, client);

      expect(requests, hasLength(1));
      expect(requests[0].headers, isNot(contains('authorization')));
      expect(field(requests[0], 'userId'), 'user-1');
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getString('smileyface-feedback.feedback-token'),
        isNull,
      );
    });

    testWidgets('forgets a whole session of smileyface that a build before '
        'kept', (tester) async {
      SharedPreferences.setMockInitialValues({
        'smileyface-feedback.account': jsonEncode({
          'accessToken': 'access-1',
          'refreshToken': 'refresh-1',
          'expiresAt': '2099-01-01T00:00:00.000Z',
          'account': ada['account'],
        }),
      });
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream, enableLogin: true);
      await _shake(tester, shakes);
      expect(find.text('Anonymous'), findsOneWidget);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.containsKey('smileyface-feedback.account'), isFalse);
    });
  });

  group('on desktops and the web', () {
    const desktops = TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    });
    Finder smiley() => find.bySemanticsLabel('Send feedback');

    /// The smiley twinkles and the cursor blinks for good: frames of a while
    /// instead of settling.
    Future<void> frames(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> open(WidgetTester tester) async {
      await tester.tap(smiley());
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await frames(tester);
    }

    testWidgets('the smiley opens the dialog, Escape closes it', (
      tester,
    ) async {
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream);
      await frames(tester);
      expect(smiley(), findsOneWidget);

      await open(tester);
      expect(find.byType(FeedbackDialog), findsOneWidget);
      expect(find.byType(FeedbackPage), findsNothing);
      expect(smiley(), findsNothing, reason: 'not in the screenshot');
      expect(find.text('Draw on the screenshot'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester);
      expect(find.byType(FeedbackDialog), findsNothing);
      expect(smiley(), findsOneWidget);
    }, variant: desktops);

    testWidgets('a click beside the dialog and Cancel close it', (
      tester,
    ) async {
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream);

      await open(tester);
      await tester.tapAt(const Offset(4, 4));
      await frames(tester);
      expect(find.byType(FeedbackDialog), findsNothing);

      await open(tester);
      await tester.tap(find.text('Cancel'));
      await frames(tester);
      expect(find.byType(FeedbackDialog), findsNothing);
    }, variant: desktops);

    testWidgets('the smiley goes where it is dragged, inside the window', (
      tester,
    ) async {
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream);
      await frames(tester);
      final window = tester.getSize(find.byType(WidgetsApp));
      final start = tester.getCenter(smiley());
      expect(start.dx, greaterThan(window.width / 2));
      expect(start.dy, greaterThan(window.height / 2));

      await tester.drag(smiley(), const Offset(-300, -200));
      await frames(tester);
      expect(tester.getCenter(smiley()), start + const Offset(-300, -200));

      await tester.drag(smiley(), const Offset(-5000, -5000));
      await frames(tester);
      expect(tester.getTopLeft(smiley()), const Offset(20, 20));
      expect(find.byType(FeedbackDialog), findsNothing);
    }, variant: desktops);

    testWidgets('Cmd or Ctrl with Enter sends it from the desktop', (
      tester,
    ) async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response('', 201);
      });
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream);
      await open(tester);

      await tester.enterText(find.byType(EditableText), 'Too much space');
      await tester.pump();
      final mac = defaultTargetPlatform == TargetPlatform.macOS;
      await tester.runAsync(
        () => http.runWithClient(() async {
          await tester.sendKeyDownEvent(
            mac ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft,
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.sendKeyUpEvent(
            mac ? LogicalKeyboardKey.metaLeft : LogicalKeyboardKey.controlLeft,
          );
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }, () => client),
      );
      await frames(tester);

      final body = latin1.decode(requests.single.bodyBytes);
      expect(body, contains('name="message"\r\n\r\nToo much space\r\n'));
      expect(
        body,
        contains(
          'name="platform"\r\n\r\n'
          '${defaultTargetPlatform.name.toLowerCase()}\r\n',
        ),
      );
      expect(body, contains('\x89PNG'));
      expect(find.byType(FeedbackDialog), findsNothing);
      expect(smiley(), findsOneWidget);
    }, variant: desktops);

    testWidgets('the intro shows in the middle of the window and goes with '
        'a tap beside it, Escape and the smiley', (tester) async {
      final shakes = StreamController<void>.broadcast();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream, intro: true);
      await frames(tester);
      expect(find.text('Feedback, one click away'), findsOneWidget);
      final window = tester.getSize(find.byType(WidgetsApp));
      final card = tester.getRect(find.byType(FeedbackIntro));
      expect(card.center.dx, closeTo(window.width / 2, 1));
      expect(card.center.dy, closeTo(window.height / 2, 1));

      await tester.tapAt(const Offset(4, 4));
      await frames(tester);
      expect(find.byType(FeedbackIntro), findsNothing);

      SmileyfaceFeedback.resetIntro();
      await _restart(tester, shakes.stream, intro: true);
      await frames(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await frames(tester);
      expect(find.byType(FeedbackIntro), findsNothing);

      SmileyfaceFeedback.resetIntro();
      await _restart(tester, shakes.stream, intro: true);
      await frames(tester);
      expect(find.byType(FeedbackIntro), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await frames(tester);
      await open(tester);
      expect(find.byType(FeedbackDialog), findsOneWidget);
    }, variant: desktops);

    testWidgets('the smiley stays where it is put, and goes back into its '
        'corner', (tester) async {
      final shakes = StreamController<void>.broadcast();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream);
      await frames(tester);
      final corner = tester.getCenter(smiley());
      expect(find.bySemanticsLabel('Back to the corner'), findsNothing);

      await tester.drag(smiley(), const Offset(-300, -200));
      await frames(tester);
      final preferences = await SharedPreferences.getInstance();
      expect(
        preferences.getDouble('smileyface-feedback.position.x'),
        lessThan(1),
      );

      await _restart(tester, shakes.stream);
      await frames(tester);
      expect(tester.getCenter(smiley()), corner + const Offset(-300, -200));
      // A badge at its bottom right, on either side of the window.
      final reset = find.bySemanticsLabel('Back to the corner');
      expect(tester.getSize(reset), const Size.square(24));
      expect(
        tester.getCenter(reset) - tester.getCenter(smiley()),
        const Offset(22, 22),
      );
      await tester.drag(smiley(), const Offset(-600, 0));
      await frames(tester);
      expect(
        tester.getCenter(reset) - tester.getCenter(smiley()),
        const Offset(22, 22),
      );
      await tester.drag(smiley(), const Offset(600, 0));
      await frames(tester);
      await tester.tap(find.bySemanticsLabel('Back to the corner'));
      await frames(tester);
      expect(tester.getCenter(smiley()), corner);
      expect(find.bySemanticsLabel('Back to the corner'), findsNothing);
      expect(preferences.getDouble('smileyface-feedback.position.x'), isNull);
    }, variant: desktops);

    testWidgets('the message is as high as the screenshot beside it', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1280, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream);
      await open(tester);
      final shot = tester.getRect(find.byType(FeedbackScreenshot));
      final composer = tester.getRect(find.byType(FeedbackComposer));
      // Who sends it above the message, both as high as the screenshot.
      final account = tester.getRect(find.byType(FeedbackAccountPanel));
      expect(composer.left, greaterThan(shot.right));
      expect(account.top, closeTo(shot.top, 1));
      expect(composer.bottom, closeTo(shot.bottom, 1));
    }, variant: desktops);

    testWidgets('the screenshot keeps its shape over the message in a narrow '
        'window', (tester) async {
      tester.view
        ..physicalSize = const Size(700, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream);
      await open(tester);
      final shot = tester.getRect(find.byType(FeedbackScreenshot));
      final composer = tester.getRect(find.byType(FeedbackComposer));
      expect(shot.bottom, lessThan(composer.top));
      expect(shot.width / shot.height, closeTo(700 / 900, 0.01));
      expect(tester.takeException(), isNull);
    }, variant: desktops);

    testWidgets(
      'in the browser of a phone or a tablet the smiley opens the '
      'page, made for them',
      (tester) async {
        feedbackOnWeb = true;
        addTearDown(() => feedbackOnWeb = false);
        tester.view
          ..physicalSize = const Size(390, 844)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final shakes = StreamController<void>();
        addTearDown(shakes.close);
        await _pumpApp(tester, shakes.stream);
        await frames(tester);
        expect(smiley(), findsOneWidget);

        await open(tester);
        expect(find.byType(FeedbackPage), findsOneWidget);
        expect(find.byType(FeedbackDialog), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Cancel'));
        await frames(tester);
        expect(find.byType(FeedbackPage), findsNothing);
        expect(smiley(), findsOneWidget);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets('the smiley is there without a store, after a moment, and '
        'no intro without one', (tester) async {
      // A store that never answers, as in an app's own widget tests, whose
      // platform channels go nowhere.
      SharedPreferencesStorePlatform.instance = _SilentStore();
      SharedPreferences.resetStatic();
      addTearDown(() => SharedPreferences.setMockInitialValues({}));
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream, intro: true);
      expect(smiley(), findsNothing);
      await frames(tester);
      expect(smiley(), findsOneWidget);
      expect(find.byType(FeedbackIntro), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('phones and tablets have no smiley', (tester) async {
      final shakes = StreamController<void>();
      addTearDown(shakes.close);
      await _pumpApp(tester, shakes.stream);
      expect(smiley(), findsNothing);
    });
  });

  group('the language', () {
    /// The app in [locale], with the feedback and its intro.
    Future<void> pumpIn(
      WidgetTester tester,
      Stream<void> shakes,
      Locale locale, {
      SmileyfaceFeedbackTexts? texts,
    }) async {
      await tester.pumpWidget(const SizedBox());
      SmileyfaceFeedback.resetIntro();
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFFFFC93C),
          locale: locale,
          supportedLocales: [locale],
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, animation, secondaryAnimation) =>
                builder(context),
          ),
          builder: (context, child) => SmileyfaceFeedback(
            url: _url,
            shakes: shakes,
            texts: texts,
            child: child!,
          ),
          home: const SizedBox(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets("is the app's: German for de-AT, Turkish for tr-TR, English "
        'for fr', (tester) async {
      final shakes = StreamController<void>.broadcast();
      addTearDown(shakes.close);
      for (final (locale, texts) in [
        (const Locale('de', 'AT'), SmileyfaceFeedbackTexts.german),
        (const Locale('tr', 'TR'), SmileyfaceFeedbackTexts.turkish),
        (const Locale('fr'), SmileyfaceFeedbackTexts.english),
      ]) {
        await pumpIn(tester, shakes.stream, locale);
        expect(find.text(texts.shakeTitle), findsOneWidget, reason: '$locale');
        expect(find.text(texts.shakeBody), findsOneWidget, reason: '$locale');
        await tester.tap(find.text(texts.gotIt));
        await _shake(tester, shakes);
        expect(find.text(texts.cancel), findsOneWidget, reason: '$locale');
        expect(find.text(texts.anonymous), findsOneWidget, reason: '$locale');
      }
      expect(
        SmileyfaceFeedbackTexts.english.shakeBody,
        'Shake your device to share feedback with your team, directly on '
        'smileyface.dev.',
      );
    });

    testWidgets("is the device's above the app, and changes with it", (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      tester.platformDispatcher.localeTestValue = const Locale('tr', 'TR');
      await tester.pumpWidget(
        SmileyfaceFeedback(
          url: _url,
          shakes: const Stream.empty(),
          child: const SizedBox(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Salla'), findsOneWidget);
      tester.platformDispatcher.localeTestValue = const Locale('de');
      await tester.pump();
      expect(find.text('Einfach schütteln'), findsOneWidget);
    });

    testWidgets("the app's texts win", (tester) async {
      final shakes = StreamController<void>.broadcast();
      addTearDown(shakes.close);
      await pumpIn(
        tester,
        shakes.stream,
        const Locale('de'),
        texts: const SmileyfaceFeedbackTexts(cancel: 'Lieber nicht'),
      );
      expect(find.text('Shake it'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await _shake(tester, shakes);
      expect(find.text('Lieber nicht'), findsOneWidget);
    });

    test('every text is there in English, German and Turkish', () {
      List<String> all(SmileyfaceFeedbackTexts t) => [
        t.title,
        t.cancel,
        t.send,
        t.sending,
        t.message,
        t.hint,
        t.undo,
        t.dictate,
        t.stopDictating,
        t.listening,
        t.speechUnavailable,
        t.failed,
        t.open,
        t.close,
        t.reset,
        t.shakeTitle,
        t.shakeBody,
        t.smileyTitle,
        t.smileyBody,
        t.dontShowAgain,
        t.gotIt,
        t.anonymous,
        t.signIn,
        t.signOut,
        t.signInTitle,
        t.email,
        t.sendCode,
        t.codeSent,
        t.code,
        t.noAccount,
        t.wrongCode,
        t.notMember,
        t.tooMany,
        t.signInFailed,
      ];
      for (final texts in [
        SmileyfaceFeedbackTexts.english,
        SmileyfaceFeedbackTexts.german,
        SmileyfaceFeedbackTexts.turkish,
      ]) {
        expect(all(texts).where((text) => text.trim().isEmpty), isEmpty);
      }
      expect(
        SmileyfaceFeedbackTexts.forLanguage('de_CH'),
        SmileyfaceFeedbackTexts.german,
      );
      expect(
        SmileyfaceFeedbackTexts.forLanguage('TR'),
        SmileyfaceFeedbackTexts.turkish,
      );
      expect(
        SmileyfaceFeedbackTexts.forLanguage('pt-BR'),
        SmileyfaceFeedbackTexts.english,
      );
    });
  });

  test("the colors are smileyface's, light and dark", () {
    const light = FeedbackPalette.light;
    const dark = FeedbackPalette.dark;
    expect(
      [light.background, light.surface, light.text, light.muted, light.line],
      const [
        Color(0xFFFBFAF6),
        Color(0xFFFFFFFF),
        Color(0xFF141414),
        Color(0xFF5C5C62),
        Color(0xFFE4DFD2),
      ],
    );
    expect(
      [dark.background, dark.surface, dark.text, dark.muted, dark.line],
      const [
        Color(0xFF0A0A0B),
        Color(0xFF111113),
        Color(0xFFEDEDEF),
        Color(0xFFA1A1A6),
        Color(0xFF232326),
      ],
    );
    expect(
      [light.accent, dark.accent],
      const [Color(0xFFFFC93C), Color(0xFFFFC93C)],
    );
  });
}

class _Parser extends RouteInformationParser<Uri> {
  @override
  Future<Uri> parseRouteInformation(RouteInformation routeInformation) =>
      SynchronousFuture(routeInformation.uri);
}

class _Delegate extends RouterDelegate<Uri>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Uri> {
  @override
  final navigatorKey = GlobalKey<NavigatorState>();

  @override
  Future<void> setNewRoutePath(Uri configuration) => SynchronousFuture(null);

  @override
  Widget build(BuildContext context) => Navigator(
    key: navigatorKey,
    pages: const [_Home()],
    onDidRemovePage: (page) {},
  );
}

class _Home extends Page<void> {
  const new();

  @override
  Route<void> createRoute(BuildContext context) => PageRouteBuilder(
    settings: this,
    pageBuilder: (context, animation, secondaryAnimation) =>
        const Center(child: Text('Home')),
  );
}

/// A store that never answers.
class _SilentStore extends SharedPreferencesStorePlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<bool> clear() => Completer<bool>().future;

  @override
  Future<Map<String, Object>> getAll() =>
      Completer<Map<String, Object>>().future;

  @override
  Future<Map<String, Object>> getAllWithParameters(
    GetAllParameters parameters,
  ) => Completer<Map<String, Object>>().future;

  @override
  Future<bool> remove(String key) => Completer<bool>().future;

  @override
  Future<bool> setValue(String valueType, String key, Object value) =>
      Completer<bool>().future;
}
