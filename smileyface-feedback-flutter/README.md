# smileyface_feedback

Shake the device to send feedback on what the app shows. A shake takes a
screenshot of the app, which shrinks from the screen into the feedback page;
the tester draws on it, writes or dictates what should be different and sends
both to a feedback URL. Cancel or back zooms the screenshot back out into the
app.

It looks like smileyface.dev, apart from the app's theme: ink, cream and
yellow, Bricolage Grotesque and Figtree, which the package brings with their
licenses, in light and dark mode.

## Use

```yaml
dependencies:
  smileyface_feedback:
    git:
      url: https://github.com/balim-eu/smileyface-feedback
      path: smileyface-feedback-flutter
```

Wrap the app's pages, e.g. in the app's `builder`, so the screenshot shows
them and whatever is open over them:

```dart
WidgetsApp.router(
  builder: (context, child) => SmileyfaceFeedback(
    url: Uri.parse('https://feedback.example.com/shop'),
    child: child!,
  ),
  …
)
```

| Parameter | Default                                                            |
| --------- | ------------------------------------------------------------------ |
| `url`     | required: where the feedback is posted                             |
| `stage`   | `staging`                                                          |
| `route`   | the router's location                                              |
| `user`    | none: `() => (id: …, email: …)` of the signed-in user              |
| `texts`   | English: `SmileyfaceFeedbackTexts(title: …, send: …)` to translate |
| `shakes`  | the accelerometer on Android, iOS and the web                      |

It posts `multipart/form-data`: `message`, `appVersion`, `buildNumber`,
`stage`, `platform`, `osVersion`, `locale`, `route`, `userId`, `email`,
`sentAt` and the drawn-on `screenshot` as a PNG. Any 2xx is sent; anything
else keeps the page open, and the tester can send again.

Dictation needs the microphone and speech recognition. iOS, in
`ios/Runner/Info.plist`:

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
