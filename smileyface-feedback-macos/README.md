# SmileyfaceFeedbackMacOS

The feedback of testers for macOS apps in SwiftUI, native: a smiley is always
over the window, pulsing and twinkling now and then. The tester drags it
anywhere in the window; a click zooms a screenshot of the window into a dialog
in its middle, with the screenshot to draw on beside the message, typed or
dictated. Escape or a click beside it closes it, ⌘-Return sends both to the
feedback URL.

It looks like smileyface.dev, apart from the app's look: ink, cream and
yellow, Bricolage Grotesque and Figtree, which the package brings with their
licenses, in light and dark mode.

## Use

The Swift package of the repository's root, its product
`SmileyfaceFeedbackMacOS`, e.g. with XcodeGen:

```yaml
packages:
  SmileyfaceFeedback:
    url: https://github.com/balim-eu/smileyface-feedback
    from: 0.2.0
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

| Parameter | Default                                                            |
| --------- | ------------------------------------------------------------------ |
| `url`     | required: where the feedback is posted                             |
| `stage`   | `staging`                                                          |
| `route`   | none: where in the app the tester is                               |
| `user`    | none: the signed-in user                                           |
| `texts`   | English: `SmileyfaceFeedbackTexts(title: …, send: …)` to translate |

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
