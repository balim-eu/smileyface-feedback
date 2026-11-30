# smileyface-feedback

Feedback from testers on what an app shows, in the look of smileyface.dev: a
screenshot of the app to draw on and a message, typed or dictated, sent to a
feedback URL. Each package is native to its platform, the web's in TypeScript
and the DOM, which the Dioxus one brings into the page of a Dioxus app, and
every one sends the same feedback.

| Package                                                    | Platform                                    | Opens with                                                        |
| ---------------------------------------------------------- | ------------------------------------------- | ----------------------------------------------------------------- |
| [smileyface-feedback-android](smileyface-feedback-android) | Android, Jetpack Compose                    | a shake                                                           |
| [smileyface-feedback-dioxus](smileyface-feedback-dioxus)   | Dioxus, smileyface-feedback-web in its page | the smiley                                                        |
| [smileyface-feedback-flutter](smileyface-feedback-flutter) | Flutter                                     | a shake on phones and tablets, the smiley on desktops and the web |
| [smileyface-feedback-ios](smileyface-feedback-ios)         | iOS and iPadOS, SwiftUI                     | a shake                                                           |
| [smileyface-feedback-macos](smileyface-feedback-macos)     | macOS, SwiftUI                              | the smiley                                                        |
| [smileyface-feedback-web](smileyface-feedback-web)         | web pages, TypeScript and the DOM           | the smiley                                                        |
| [smileyface-feedback-windows](smileyface-feedback-windows) | Windows, WinUI 3                            | the smiley                                                        |

Some package managers take a package only from the root of a git repository:
the Swift packages are products of the [Package.swift](Package.swift) there,
and smileyface-feedback-web is the npm package `smileyface-feedback` of the
[package.json](package.json) there, with its build in the repository. Every
other package is taken from its folder.

## What every package does

As the app opens, an intro in the middle of the screen or the window, over the
dimmed app, says what to do: to shake phones and tablets, to click the smiley
on desktops and the web. It has "Don't show again" and Got it, and shows once
each time the app starts, on the web once a session of the tab, until the
tester ticks it; the option `intro` of each package leaves it out. Where the
tester drags the smiley stays for the next time; away from its corner, a badge
at its bottom right puts it back. An empty feedback URL keeps the feedback there all the
same, and sending it fails.

## What the URL receives

One `POST` to the feedback URL, query included, as `multipart/form-data`:

| Part                        | Content                                                |
| --------------------------- | ------------------------------------------------------ |
| `message`                   | what the tester wrote or dictated                      |
| `appVersion`, `buildNumber` | the version of the app and its build                   |
| `stage`                     | the stage of the app, e.g. `staging`                   |
| `platform`                  | `android`, `ios`, `macos`, `windows`, `linux` or `web` |
| `osVersion`                 | the version of the operating system, empty on the web  |
| `locale`                    | the language of the app, e.g. `en`                     |
| `route`                     | where in the app the tester was, if the app tells      |
| `userId`, `email`           | the signed-in user, left out without one               |
| `sentAt`                    | when it was sent, in ISO 8601 and UTC                  |
| `screenshot`                | `screenshot.png`, the screenshot with the drawing      |

Any 2xx is sent; anything else, redirects too, keeps the feedback open, and
the tester can send again. There is no auth header: put a secret into the
URL, e.g. `?token=…`. On the web, answer with `Access-Control-Allow-Origin`.

## Checks

Each package has its checks in its README; [CI](.github/workflows/ci.yml) runs
them on the system it builds on when the package changes, the Windows one on
Windows.
