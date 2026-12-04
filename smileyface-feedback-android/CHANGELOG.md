# Changelog

## 0.6.0

- The phone of the intro is on the square of smileyface's logo, its corners rounded by 0.2237 of its side.

## 0.5.0

- The colors of smileyface, as smileyface-dev's: light is ink #141414 on cream #FBFAF6 with white cards and line #E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and line #232326, the yellow #FFC93C of the smiley in both; light or dark as the device is.
- The app's language, the locale of its configuration: English, German and Turkish built in, `SmileyfaceFeedbackTexts.English`, `German`, `Turkish` and `forLanguage`. `texts` is optional; given, it wins.
- The intro in a line: "Shake your device to share feedback with your team, directly on smileyface.dev."

## 0.4.0

- Who sends the feedback, above the message: Anonymous, or with `enableLogin` the tester's account of smileyface, which signs in with a code of six digits by email at the feedback URL itself, `/code` and `/session` after its path, its key kept. A member of the project or the team gets a feedback token of the smileyface api, which names the account in this project's feedback alone, for 30 days: never a session of smileyface, so whatever else runs in the app can do nothing else with it. Signed in, the feedback shows the account's picture and name with Sign out, keeps the token in the preferences until it ends, then signs out, and the feedback goes as the account: its `userId` and `email`, and the token as `Authorization: Bearer`. The sign-in says when the account isn't one of the project's and after too many tries.
- Texts: `anonymous`, `signIn`, `signOut`, `signInTitle`, `email`, `sendCode`, `codeSent`, `code`, `noAccount`, `wrongCode` and `signInFailed`.

## 0.3.1

- Nothing of its own: the release of the badge that puts the smiley back on desktops and the web.

## 0.3.0

- The intro as the app opens, a dialog in the middle of the screen over the dimmed app: to shake the device, with "Don't show again" and Got it. Once each time the app starts until it is ticked; back and a tap beside it close it too; `intro = false` leaves it out.
- Texts: `shakeTitle`, `shakeBody`, `dontShowAgain` and `gotIt`.

## 0.2.1

- Without a `url`, an empty one, the feedback is there all the same, and sending it fails.

## 0.2.0

- `SmileyfaceFeedback`, the feedback of smileyface-feedback for Android in Jetpack Compose: a shake zooms a screenshot of the app into a page over it, to draw on it, write or dictate the message and send both.
