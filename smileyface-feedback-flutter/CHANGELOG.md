# Changelog

## 0.2.1

- Without a `url`, e.g. `Uri()`, the feedback is there all the same, and sending it fails, instead of staying at Sending….

## 0.2.0

- The feedback of allango buddy in the look of smileyface.dev: a shake takes a screenshot, which shrinks from the screen into a page with Cancel and Send, the inks to draw on it with and Undo, and the message, typed or dictated.
- It posts the fields of allango buddy's feedback: `message`, `appVersion`, `buildNumber`, `stage`, `platform`, `osVersion`, `locale`, `route`, `userId`, `email`, `sentAt` and the drawn-on `screenshot`.
- `SmileyfaceFeedback` takes `url` as a `Uri`, `stage`, `route`, `user`, `texts` and `shakes`. `SmileyfaceFeedbackConfig`, `SmileyfaceFeedbackBlocObserver`, `database`, `isSupported` and the intro are gone, and so are forui, flutter_hooks, bloc, shake, path_provider and logging.
- Desktops and the web have their own feedback: a smiley over the app, which pulses and twinkles, the tester drags anywhere in the window and clicks to open a dialog in the middle of the window, the screenshot zooming into it beside the message. Escape and a click beside it close it, Cmd or Ctrl with Enter sends. Phones and tablets keep the shake and the page.
- Flutter 3.50 and Dart 3.14.

## 0.1.0

- `SmileyfaceFeedback`, the feedback of tek/flutter-app 0.1.8 as a package: shake to open, a "Shake it" intro on the first start, a sheet with the screenshot, the message, dictation and send, and the state of the app in the report.
- `SmileyfaceFeedbackConfig` for the look and `SmileyfaceFeedbackTexts` for what it says.
- The look of smileyface.dev: its colors, Bricolage Grotesque and Figtree, the sheet like the form sheets of the smileyface app with the screenshot as a pending attachment, and the row of its chat composer.
