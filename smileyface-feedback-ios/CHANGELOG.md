# Changelog

## 0.3.1

- Nothing of its own: the release of the badge that puts the smiley back on desktops and the web.

## 0.3.0

- The intro as the app opens, a dialog in the middle of the screen over the dimmed app: to shake the device, with "Don't show again" and Got it. Once each time the app starts until it is ticked; `intro: false` leaves it out.
- Texts: `shakeTitle`, `shakeBody`, `dontShowAgain` and `gotIt`.

## 0.2.1

- `url` is optional: without one, `nil`, the feedback is there all the same, and sending it fails.

## 0.2.0

- `smileyfaceFeedback(url:stage:route:user:texts:)`, the feedback of smileyface-feedback for iPhone and iPad in SwiftUI: a shake zooms a screenshot of the screen into a page in a window of its own over the app, to draw on it, write or dictate the message and send both.
