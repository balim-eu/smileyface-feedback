# SmileyfaceFeedbackMacOS

The feedback of testers for macOS apps in SwiftUI, native: a smiley, the logo
of smileyface, is always over the window, pulsing and twinkling now and then.
The tester drags it anywhere in the window; a click zooms a screenshot of the
window into a dialog in its middle, with the screenshot to draw on beside the
message, typed or dictated. Escape or a click beside it closes it, ⌘-Return
sends both to the feedback URL.

As the app opens, an intro in the middle of the window, over the dimmed app,
says what the smiley does, "Click the smiley to share feedback with your team,
directly on smileyface.dev.", with "Don't show again" and Got it: once each
time the app starts, until the tester ticks it. Where the tester drags the
smiley stays for the next time; away from its corner, a badge at its bottom
right puts it back. Beside the screenshot the message is as high as it, with
the microphone and what went wrong or that it listens at its foot.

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
`SmileyfaceFeedbackMacOS`, e.g. with XcodeGen:

```yaml
packages:
  SmileyfaceFeedback:
    url: https://github.com/balim-eu/smileyface-feedback
    from: 0.6.0
targets:
  Shop:
    dependencies:
      - package: SmileyfaceFeedback
        product: SmileyfaceFeedbackMacOS
```

Put it on the root view of the window, where testers use it, e.g. in staging
builds:

```swift
import SmileyfaceFeedbackMacOS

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
`macos`: see [the repository's README](../README.md).

Dictation needs the microphone and speech recognition, in `Info.plist`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>Listens to spoken feedback in test builds.</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>Turns spoken feedback into text in test builds.</string>
```

and in the App Sandbox the outgoing connections and the microphone,
`ENABLE_OUTGOING_NETWORK_CONNECTIONS` and `ENABLE_RESOURCE_ACCESS_AUDIO_INPUT`
of Xcode.

## Verify

```sh
swift test   # at the root of the repository
```
