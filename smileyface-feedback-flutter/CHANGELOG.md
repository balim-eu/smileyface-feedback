# Changelog

## 0.6.0

- The smiley is the logo of smileyface, as smileyface.dev and its app show it: the winking face on the yellow square, its corners rounded by 0.2237 of its side, which pulses as a square, its sparkles off its corners and its open eye blinking; the intro's picture too. The phone of the intro of shaking is on the square too.
- In the browser of a phone or a tablet the smiley opens the page of phones and tablets, made for their screens, their touch and their keyboards, rather than the dialog of desktops.
- In a narrow window the screenshot over the message keeps its shape, which it lost to the width of the dialog.

## 0.5.0

- The colors of smileyface, as smileyface-dev's: light is ink #141414 on cream #FBFAF6 with white cards and line #E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and line #232326, the yellow #FFC93C of the smiley in both; light or dark as the device is, and the message field's focus as smileyface's fields have it.
- The app's language, the locale of its `Localizations`, else the device's, and with it when it changes: English, German and Turkish built in, `SmileyfaceFeedbackTexts.english`, `.german`, `.turkish` and `.forLanguage`. `texts` is optional; given, it wins.
- The intro in a line: "Shake your device to share feedback with your team, directly on smileyface.dev.", on desktops and the web "Click the smiley …".

## 0.4.0

- Who sends the feedback, above the message: Anonymous, or with `enableLogin` the tester's account of smileyface, which signs in with a code of six digits by email at the feedback URL itself, `/code` and `/session` after its path, its key kept. A member of the project or the team gets a feedback token of the smileyface api, which names the account in this project's feedback alone, for 30 days: never a session of smileyface, so whatever else runs in the app can do nothing else with it. Signed in, the feedback shows the account's picture and name with Sign out, keeps the token in shared_preferences until it ends, then signs out, and the feedback goes as the account: its `userId` and `email`, and the token as `Authorization: Bearer`. The sign-in says when the account isn't one of the project's and after too many tries.
- Texts: `anonymous`, `signIn`, `signOut`, `signInTitle`, `email`, `sendCode`, `codeSent`, `code`, `noAccount`, `wrongCode` and `signInFailed`. `SmileyfaceAccount` is exported.

## 0.3.1

- The button that puts the smiley back is a badge at its bottom right, on either side of the window, over the smiley and moving with it, dragged too; it shows away from its corner only, as before. The intro says the arrow at its bottom right puts it back.

## 0.3.0

- The intro as the app opens, a dialog in the middle of the window over the dimmed app: to shake phones and tablets, to click the smiley on desktops and the web, with "Don't show again" and Got it. Once each time the app starts until it is ticked; `intro: false` leaves it out.
- The smiley stays where the tester puts it, kept with shared_preferences; away from its corner, a button beside it puts it back.
- The message of the dialog is as high as the screenshot beside it, with the microphone and what went wrong or that it listens at its foot, the field of the page too.
- Texts: `reset`, `shakeTitle`, `shakeBody`, `smileyTitle`, `smileyBody`, `dontShowAgain` and `gotIt`.
- The smiley waits for the store a moment at most, then shows in its corner, e.g. in an app's widget tests, whose platform channels never answer; the intro waits for it. `SmileyfaceFeedback.resetIntro()` shows the intro again, for tests.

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
