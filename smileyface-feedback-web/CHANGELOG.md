# Changelog

## 0.6.0

- The smiley is the logo of smileyface, as smileyface.dev and its app show it: the winking face on the yellow square, its corners rounded by 0.2237 of its side, which pulses as a square, its sparkles off its corners and its open eye blinking; the intro's picture too.
- On phones and tablets a tap opens the feedback, also one that moves a few pixels as a finger does, which moved the smiley a bit instead; a long press neither selects nor calls up a menu. The message takes the focus once the tester taps it, its keyboard not over the screenshot.
- The screenshot is drawn at the size of the window, never of the whole page: on a long page Safari on iPhones and iPads drew nothing or ran out of memory, and every image and gradient of the page kept the dialog waiting 0.1 seconds longer, now a few at most. What sticks to the window as the page scrolls, e.g. its header, is where it sticks.

## 0.5.0

- The colors of smileyface, as smileyface-dev's: light is ink #141414 on cream #FBFAF6 with white cards and line #E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and line #232326, the yellow #FFC93C of the smiley in both; light or dark as the device is, and the message field's focus as smileyface's fields have it.
- The page's language, the `lang` of `<html>`, else the browser's, or `locale`: English, German and Turkish built in, `englishTexts`, `germanTexts`, `turkishTexts` and `textsForLanguage`, and `texts` goes over them. When the page changes its `lang`, the smiley and the intro change with it.
- The intro in a line: "Click the smiley to share feedback with your team, directly on smileyface.dev."

## 0.4.0

- Who sends the feedback, above the message: Anonymous, or with `enableLogin` the tester's account of smileyface, which signs in with a code of six digits by email at the feedback URL itself, `/code` and `/session` after its path, its key kept. A member of the project or the team gets a feedback token of the smileyface api, which names the account in this project's feedback alone, for 30 days: never a session of smileyface, so a script of the page that takes it can do nothing else with it. Signed in, the feedback shows the account's picture and name with Sign out, keeps the token in localStorage until it ends, then signs out, and the feedback goes as the account: its `userId` and `email`, and the token as `Authorization: Bearer`. The sign-in says when the account isn't one of the project's and after too many tries (`notMember`, `tooMany` of the texts).
- Texts: `anonymous`, `signIn`, `signOut`, `signInTitle`, `email`, `sendCode`, `codeSent`, `code`, `noAccount`, `wrongCode` and `signInFailed`.

## 0.3.1

- The button that puts the smiley back is a badge at its bottom right, on either side of the window, over the smiley and moving with it, dragged too; it shows away from its corner only, as before. The intro says the arrow at its bottom right puts it back.

## 0.3.0

- The intro as the page opens, a dialog in the middle of the window over the dimmed page: what the smiley does, "Don't show again" and Got it. Once a session of the tab until it is ticked; Got it, Escape, a click beside it and the feedback opening close it; `intro: false` leaves it out.
- The smiley stays where the tester puts it, on the next pages too; away from its corner, a button beside it puts it back.
- Beside the screenshot the message is as high as it, with the microphone and what went wrong or that it listens at its foot and a ring of focus.
- Texts: `reset`, `smileyTitle`, `smileyBody`, `dontShowAgain` and `gotIt`.

## 0.2.1

- Without a `url`, an empty one, the feedback is there all the same, and sending it fails: it posted to the page before.
- The screenshot leaves out `<noscript>`, which the page never shows with JavaScript on: drawn from the DOM, its text stood above the page.

## 0.2.0

- `attachFeedback`, the feedback of smileyface-feedback for web pages in TypeScript and the DOM: a smiley over the page that pulses and twinkles, which the tester drags anywhere in the window and clicks to zoom a screenshot of the window into a dialog in its middle, to draw on it, write or dictate the message with the speech recognition of the browser and send both.
- The screenshot is the page drawn from its DOM, or the app's own through `capture`.
- The npm package `smileyface-feedback` of the package.json at the root of the repository, with `dist/` built in.
