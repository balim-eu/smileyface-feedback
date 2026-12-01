# SmileyfaceFeedbackIOS

The feedback of testers for iPhone and iPad apps in SwiftUI, native: a shake of
the device takes a screenshot of the screen, which shrinks into the feedback
page over everything the app shows, its sheets and alerts too. The tester
draws on it, writes or dictates what should be different and sends both to the
feedback URL. Cancel zooms the screenshot back out into the app.

As the app opens, an intro in the middle of the screen, over the dimmed app,
says it in a line, "Shake your device to share feedback with your team,
directly on smileyface.dev.", with "Don't show again" and Got it: once each
time the app starts, until the tester ticks it.

It looks like smileyface, apart from the app's look, light or dark as the
device is: light is ink #141414 on cream #FBFAF6 with white cards and line
#E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and line #232326, the
yellow #FFC93C of the smiley in both, with Bricolage Grotesque and Figtree,
which the package brings with their licenses.

It speaks the app's language, the `locale` of its environment: English,
German and Turkish are built in, `SmileyfaceFeedbackTexts.english`, `.german`
and `.turkish`, and `SmileyfaceFeedbackTexts.forLanguage("de-AT")` gives the
one of a language, English for any other.

## Use

The Swift package of the repository's root, its product
`SmileyfaceFeedbackIOS`, e.g. with XcodeGen:

```yaml
packages:
  SmileyfaceFeedback:
    url: https://github.com/balim-eu/smileyface-feedback
    from: 0.5.0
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

| Parameter     | Default                                                                               |
| ------------- | ------------------------------------------------------------------------------------- |
| `url`         | required: where the feedback is posted                                                |
| `stage`       | `staging`                                                                             |
| `route`       | none: where in the app the tester is                                                  |
| `user`        | none: the signed-in user                                                              |
| `texts`       | the language's: `SmileyfaceFeedbackTexts(title: …, send: …)`, left-out fields English |
| `intro`       | true: the intro as the app opens; false leaves it out                                 |
| `enableLogin` | false: Anonymous; true: testers sign in with their account of smileyface              |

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
