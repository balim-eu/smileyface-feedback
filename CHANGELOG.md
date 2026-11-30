# Changelog

## 0.2.0

- The feedback of allango buddy in the look of smileyface.dev: a shake takes a screenshot, which shrinks from the screen into a page with Cancel and Send, the inks to draw on it with and Undo, and the message, typed or dictated.
- It posts the fields of allango buddy's feedback: `message`, `appVersion`, `buildNumber`, `stage`, `platform`, `osVersion`, `locale`, `route`, `userId`, `email`, `sentAt` and the drawn-on `screenshot`.
- `SmileyfaceFeedback` takes `url` as a `Uri`, `stage`, `route`, `user`, `texts` and `shakes`. `SmileyfaceFeedbackConfig`, `SmileyfaceFeedbackBlocObserver`, `database`, `isSupported` and the intro are gone, and so are forui, flutter_hooks, bloc, shake, path_provider and logging.
- Flutter 3.50 and Dart 3.14.

## 0.1.0

- `SmileyfaceFeedback`, the feedback of tek/flutter-app 0.1.8 as a package: shake to open, a "Shake it" intro on the first start, a sheet with the screenshot, the message, dictation and send, and the state of the app in the report.
- `SmileyfaceFeedbackConfig` for the look and `SmileyfaceFeedbackTexts` for what it says.
- The look of smileyface.dev: its colors, Bricolage Grotesque and Figtree, the sheet like the form sheets of the smileyface app with the screenshot as a pending attachment, and the row of its chat composer.
