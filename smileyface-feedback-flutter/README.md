# smileyface_feedback

Feedback from testers on what the app shows, in the look of smileyface.dev:
ink, cream and yellow, Bricolage Grotesque and Figtree, which the package
brings with their licenses, in light and dark mode, apart from the app's
theme.

As the app opens, an intro in the middle of the window, over the dimmed app,
says what to do, to shake phones and tablets or to click the smiley, with "Don't
show again" and Got it: once each time the app starts, until the tester ticks
it. Where the tester drags the smiley stays for the next time; away from its
corner, a badge at its bottom right puts it back. Beside the screenshot the message is as
high as it, with the microphone and what went wrong or that it listens at its
foot.

- **Phones and tablets**, Android and iOS: a shake takes a screenshot of the
  app, which shrinks from the screen into the feedback page. The tester draws
  on it, writes or dictates what should be different and sends both. Cancel
  or back zooms the screenshot back out into the app.
- **Desktops and the web**, macOS, Windows, Linux and browsers: a smiley is
  always over the app, pulsing and twinkling now and then. The tester drags
  it anywhere in the window; a click takes the screenshot into a dialog in the
  middle of the window, with the screenshot to draw on beside the message.
  Escape or a click beside it closes it, Cmd or Ctrl with Enter sends.

## Use

```yaml
dependencies:
  smileyface_feedback:
    git:
      url: https://github.com/balim-eu/smileyface-feedback
      path: smileyface-feedback-flutter
```

Wrap the app's pages, e.g. in the app's `builder`, so the screenshot shows
them and whatever is open over them, and the smiley is over all of them:

```dart
WidgetsApp.router(
  builder: (context, child) => SmileyfaceFeedback(
    url: Uri.parse('https://feedback.example.com/shop'),
    child: child!,
  ),
  …
)
```

| Parameter     | Default                                                                  |
| ------------- | ------------------------------------------------------------------------ |
| `url`         | required: where the feedback is posted                                   |
| `stage`       | `staging`                                                                |
| `route`       | the router's location                                                    |
| `user`        | none: `() => (id: …, email: …)` of the signed-in user                    |
| `texts`       | English: `SmileyfaceFeedbackTexts(title: …, send: …)` to translate       |
| `intro`       | true: the intro as the app opens; false leaves it out                    |
| `enableLogin` | false: Anonymous; true: testers sign in with their account of smileyface |
| `shakes`      | the accelerometer on Android, iOS and the web                            |

It posts `multipart/form-data`: `message`, `appVersion`, `buildNumber`,
`stage`, `platform`, `osVersion`, `locale`, `route`, `userId`, `email`,
`sentAt` and the drawn-on `screenshot` as a PNG. Any 2xx is sent; anything
else keeps the page open, and the tester can send again.

Dictation needs the microphone and speech recognition. iOS and macOS, in
`ios/Runner/Info.plist` and `macos/Runner/Info.plist`, and on macOS the
`com.apple.security.device.audio-input` entitlement:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>Listens to spoken feedback in test builds.</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>Turns spoken feedback into text in test builds.</string>
```

Android, e.g. in `android/app/src/staging/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<queries>
    <intent>
        <action android:name="android.speech.RecognitionService" />
    </intent>
</queries>
```

## Verify

```sh
flutter analyze
flutter test
```
