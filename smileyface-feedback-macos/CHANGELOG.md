# Changelog

## 0.3.1

- The button that puts the smiley back is a badge at its bottom right, on either side of the window, over the smiley and moving with it, dragged too; it shows away from its corner only, as before. The intro says the arrow at its bottom right puts it back.

## 0.3.0

- The intro as the app opens, a dialog in the middle of the window over the dimmed window: what the smiley does, with "Don't show again" and Got it. Once each time the app starts until it is ticked; `intro: false` leaves it out.
- The smiley stays where the tester puts it, in the app's user defaults; away from its corner, a button beside it puts it back.
- Beside the screenshot the message is as high as it, with the microphone and what went wrong or that it listens at its foot and a ring of focus.
- Texts: `reset`, `smileyTitle`, `smileyBody`, `dontShowAgain` and `gotIt`.

## 0.2.1

- `url` is optional: without one, `nil`, the feedback is there all the same, and sending it fails.

## 0.2.0

- `smileyfaceFeedback(url:stage:route:user:texts:)`, the feedback of smileyface-feedback for macOS in SwiftUI: a smiley over the window that pulses and twinkles, which the tester drags anywhere in it and clicks to zoom a screenshot of the window into a dialog in its middle, to draw on it, write or dictate the message and send both.
