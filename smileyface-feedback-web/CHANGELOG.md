# Changelog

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
