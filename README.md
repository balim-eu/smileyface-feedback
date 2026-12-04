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
dimmed app, says it in a line: "Click the smiley to share feedback with your
team, directly on smileyface.dev.", on phones and tablets "Shake your device
…". It has "Don't show again" and Got it, and shows once each time the
app starts, on the web once a session of the tab, until the tester ticks it;
the option `intro` of each package leaves it out. Where the tester drags the
smiley stays for the next time; away from its corner, a badge at its bottom
right puts it back. An empty feedback URL keeps the feedback there all the
same, and sending it fails. The smiley is the logo of smileyface, as
smileyface.dev and its app show it: the winking face on the yellow square,
its corners rounded by 0.2237 of its side.

It speaks the language of the app: English, German and Turkish are built in,
picked by the language the app's UI shows, else the device's, else English.
The texts an app gives win, all of them or, on the web, the ones it gives;
each package has the three sets and a lookup by language to start from. It
is light or dark as the device is, and switches with it while it is open (on
Windows the dialog the next time it opens), in the colors of smileyface: light is ink #141414 on cream #FBFAF6 with white
cards and line #E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and
line #232326, and the yellow #FFC93C of the smiley in both.

Above the message the feedback shows who sends it: Anonymous, unless the
option `enableLogin` of each package, false unless given, lets testers sign
in with their account of smileyface. Then Sign in asks for the email, the
smileyface api emails a code of six digits, and the code signs in; the
feedback shows the account's picture and name, with Sign out, and the
account stays signed in on the device until then, or for 30 days.

## Signing in

With `enableLogin`, the packages sign in at the feedback URL itself, `/code`
and `/session` after its path, its query and so the project's key kept, e.g.
`https://api.smileyface.dev/projects/<id>/feedback/code?token=<key>`, as JSON:

| Request                                       | Answer                                                                                                                                                                                    |
| --------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `POST …/feedback/code` `{"email"}`            | `204` once the code is emailed; `404` without an account of smileyface for it, `429` after too many                                                                                       |
| `POST …/feedback/session` `{"email", "code"}` | `{"token", "expiresAt", "account": {"id", "email", "name", "avatarUrl"?}}`; `401` for a wrong code, `403` `not_member` for an account that is none of the project's, `429` after too many |

The token names the account in the feedback of this project alone, for 30
days, and only for one of the project's members or the team: it is no
session of smileyface, which never reaches the app. The app runs on sites and
devices of its own, where whatever else runs may read what it keeps; a token
taken there can only send this project's feedback under this name. The
packages keep it where they keep the smiley's place, send the feedback as the
account until it ends, then sign out: nothing renews it, the tester signs in
again. A whole session of smileyface that a build of 0.4.0 before kept goes
as soon as the package reads its account.

## What the URL receives

One `POST` to the feedback URL, query included, as `multipart/form-data`:

| Part                        | Content                                                                    |
| --------------------------- | -------------------------------------------------------------------------- |
| `message`                   | what the tester wrote or dictated                                          |
| `appVersion`, `buildNumber` | the version of the app and its build                                       |
| `stage`                     | the stage of the app, e.g. `staging`                                       |
| `platform`                  | `android`, `ios`, `macos`, `windows`, `linux` or `web`                     |
| `osVersion`                 | the version of the operating system, empty on the web                      |
| `locale`                    | the language of the app, e.g. `en`                                         |
| `route`                     | where in the app the tester was, if the app tells                          |
| `userId`, `email`           | the account signed in, else the app's signed-in user, left out without one |
| `sentAt`                    | when it was sent, in ISO 8601 and UTC                                      |
| `screenshot`                | `screenshot.png`, the screenshot with the drawing                          |

Any 2xx is sent; anything else, redirects too, keeps the feedback open, and
the tester can send again. With an account signed in, it comes with
`Authorization: Bearer` and the account's feedback token; else there is no auth
header: put a secret into the URL, e.g. `?token=…`. On the web, answer with
`Access-Control-Allow-Origin`, and a preflight when it has the header.

## Checks

Each package has its checks in its README; [CI](.github/workflows/ci.yml) runs
them on the system it builds on when the package changes, the Windows one on
Windows.
