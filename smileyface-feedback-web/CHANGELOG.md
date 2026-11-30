# Changelog

## 0.2.1

- Without a `url`, an empty one, the feedback is there all the same, and sending it fails: it posted to the page before.
- The screenshot leaves out `<noscript>`, which the page never shows with JavaScript on: drawn from the DOM, its text stood above the page.

## 0.2.0

- `attachFeedback`, the feedback of smileyface-feedback for web pages in TypeScript and the DOM: a smiley over the page that pulses and twinkles, which the tester drags anywhere in the window and clicks to zoom a screenshot of the window into a dialog in its middle, to draw on it, write or dictate the message with the speech recognition of the browser and send both.
- The screenshot is the page drawn from its DOM, or the app's own through `capture`.
- The npm package `smileyface-feedback` of the package.json at the root of the repository, with `dist/` built in.
