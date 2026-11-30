# SmileyfaceFeedbackIOS

The feedback of testers for iPhone and iPad apps in SwiftUI, native: a shake of
the device takes a screenshot of the screen, which shrinks into the feedback
page over everything the app shows, its sheets and alerts too. The tester
draws on it, writes or dictates what should be different and sends both to the
feedback URL. Cancel zooms the screenshot back out into the app.

As the app opens, an intro in the middle of the screen, over the dimmed app,
says to shake it, with "Don't show again" and Got it: once each time the app
starts, until the tester ticks it.

It looks like smileyface.dev, apart from the app's look: ink, cream and
yellow, Bricolage Grotesque and Figtree, which the package brings with their
licenses, in light and dark mode.

## Use

The Swift package of the repository's root, its product
`SmileyfaceFeedbackIOS`, e.g. with XcodeGen:

```yaml
packages:
  SmileyfaceFeedback:
    url: https://github.com/balim-eu/smileyface-feedback
    from: 0.4.0
targets:
  Shop:
    dependencies:
      - package: SmileyfaceFeedback
        product: SmileyfaceFeedbackIOS
```

Put it on the root view of the app, where testers use it, e.g. in staging
builds:

```swift
import SmileyfaceFeedbackIOS

WindowGroup {
  RootView()
    .smileyfaceFeedback(
      url: URL(string: "https://feedback.example.com/shop")!,
      stage: "staging",
      route: { router.path },
      user: { session.user.map { SmileyfaceFeedbackUser(id: $0.id, email: $0.email) } }
    )
}
```

| Parameter     | Default                                                                  |
| ------------- | ------------------------------------------------------------------------ |
| `url`         | required: where the feedback is posted                                   |
| `stage`       | `staging`                                                                |
| `route`       | none: where in the app the tester is                                     |
| `user`        | none: the signed-in user                                                 |
| `texts`       | English: `SmileyfaceFeedbackTexts(title: …, send: …)` to translate       |
| `intro`       | true: the intro as the app opens; false leaves it out                    |
| `enableLogin` | false: Anonymous; true: testers sign in with their account of smileyface |

It posts what every package of smileyface-feedback posts, with `platform`
`ios`: see [the repository's README](../README.md). The shake comes from the
accelerometer, which the Simulator has none of: try it on a device.

Dictation needs the microphone and speech recognition, in `Info.plist`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>Listens to spoken feedback in test builds.</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>Turns spoken feedback into text in test builds.</string>
```

## Verify

```sh
xcodebuild test -scheme smileyface-feedback-Package -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -only-testing:SmileyfaceFeedbackIOSTests
```
