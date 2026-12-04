# smileyface-feedback-web

The feedback of testers for web pages, in TypeScript and the DOM, without a
framework: a smiley, the logo of smileyface, is always over the page, pulsing
and twinkling now and then. The tester drags it anywhere in the window; a click
takes a screenshot of the window, which zooms into a dialog in its middle, to
draw on beside the message, typed or dictated. Escape or a click beside it
closes it, Cmd or Ctrl with Enter sends. It works in browsers on desktops and
phones, in Electron, in the webviews of Tauri and Dioxus and in the pages of
browser extensions.

As the app opens, an intro in the middle of the window, over the dimmed app,
says what the smiley does, "Click the smiley to share feedback with your team,
directly on smileyface.dev.", with "Don't show again" and Got it: once each
time the app starts, on the web once a session of the tab, until the tester
ticks it.
Where the tester drags the smiley stays for the next time; away from its corner,
a badge at its bottom right puts it back. Beside the screenshot the message is
as high as it, with the microphone and what went wrong or that it listens at
its foot.

It looks like smileyface, apart from the page's look, in light and dark mode
as the device is: light is ink #141414 on cream #FBFAF6 with white cards and
line #E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and line #232326,
the yellow #FFC93C of the smiley in both, with Bricolage Grotesque and
Figtree, which the package brings with their licenses in `fonts/`. It lives in
a shadow root of its own, so the page's styles stay out and its own stay in.

It speaks the page's language, the `lang` of `<html>`, else the browser's:
English, German and Turkish are built in, `englishTexts`, `germanTexts` and
`turkishTexts`, and `textsForLanguage('de-AT')` gives the one of a language,
English for any other. When the page changes its `lang`, the smiley and the
intro change with it.

## Use

The [package.json](../package.json) at the root of the repository makes it the
npm package `smileyface-feedback`, which an app installs from GitHub at its
tag:

```json
"dependencies": {
	"smileyface-feedback": "github:balim-eu/smileyface-feedback#0.6.0"
}
```

npm fetches GitHub's tarball of the tag, without git, and `package-lock.json`
pins its commit.

Attach it once the page is in the browser:

```ts
import { attachFeedback } from 'smileyface-feedback';

const feedback = attachFeedback({
	url: 'https://feedback.example.com/shop?token=…',
	stage: 'staging',
	appVersion: '1.4.0',
	user: () => session.user && { id: session.user.id, email: session.user.email }
});
// feedback.detach() takes it off the page again.
```

To keep it out of production, import it where the build drops it, e.g. behind
a stage the bundler knows: production has none of its code then.

```ts
if (import.meta.env.STAGE !== 'production') {
	const { attachFeedback } = await import('smileyface-feedback');
	attachFeedback({ url: import.meta.env.FEEDBACK_URL, stage: import.meta.env.STAGE });
}
```

| Option        | Default                                                                                 |
| ------------- | --------------------------------------------------------------------------------------- |
| `url`         | required: where the feedback is posted                                                  |
| `stage`       | `staging`                                                                               |
| `appVersion`  | empty                                                                                   |
| `buildNumber` | empty                                                                                   |
| `route`       | the page's path: a value or a function, e.g. the route of the app's router              |
| `user`        | none: `{ id, email }` of the signed-in user, or a function that gives it                |
| `locale`      | the `lang` of `<html>`, else the browser's: the language of the texts and to dictate in |
| `platform`    | `web`, e.g. `macos` in a desktop app                                                    |
| `osVersion`   | empty                                                                                   |
| `texts`       | the built-in texts of the language: `{ title: …, send: … }` goes over them              |
| `intro`       | true: the intro as the page opens; false leaves it out                                  |
| `enableLogin` | false: Anonymous; true: testers sign in with their account of smileyface                |
| `capture`     | the page drawn from its DOM: the app's own screenshot, e.g. Electron's                  |

`attachFeedback` gives `open()`, which opens the feedback as a click on the
smiley does, `update(options)`, e.g. for the route of an app whose page's path
doesn't follow its router, and `detach()`. While the dialog is open, its
element on the page, `<smileyface-feedback>`, has the attribute `open`, e.g. for
the popup of a browser extension to grow:
`body:has(> smileyface-feedback[open]) { min-height: 37.5rem }`.

It posts what every package of smileyface-feedback posts: see
[the repository's README](../README.md). The feedback URL answers with
`Access-Control-Allow-Origin` for the page's origin, or `*`.

### The screenshot

A page can't take a screenshot of itself without asking the tester, so the
package draws the page from its DOM with
[modern-screenshot](https://github.com/qq15725/modern-screenshot): what the
page shows where it is scrolled to, its scrolled boxes as they are scrolled and
what is fixed to the window. Images of other origins need CORS; what the DOM
doesn't hold, like the inside of iframes, may stay empty. An app with a
screenshot of its own passes `capture`, e.g. a desktop app the PNG of its
window.

Under a Content Security Policy, the screenshot needs `img-src data:`, and
sending needs `connect-src` of the feedback URL: the package's styles are a
stylesheet it constructs, a `<style>` in Safari before 16.4, which needs
`style-src 'unsafe-inline'`, and its fonts come from its own bytes.

### Dictation

The microphone button dictates with the speech recognition of the browser, the
Web Speech API, after the browser asked the tester for the microphone: Chrome,
Edge and Safari have it. Where there is none or it is refused, e.g. Firefox,
Electron and most webviews, the dialog says so.

## Verify

```sh
npm ci
npx playwright install chromium webkit
npm run check
npm run lint
npm test
npm run build
```

The tests run in Chromium and in WebKit, the engine of Safari and of the
webviews of Apple. `npm run build` writes `dist/`, which is in the
repository for npm's git dependencies: CI fails when it is not the build of the
sources. `scripts/fonts.sh` makes `fonts/` from the fonts of
smileyface-feedback-flutter.
