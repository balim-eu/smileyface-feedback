# smileyface-feedback-dioxus

The feedback of testers for Dioxus apps, on the web, the desktop, iOS and
Android: the `SmileyfaceFeedback` component puts
[smileyface-feedback-web](../smileyface-feedback-web) into the app's page,
which is a page on every platform of Dioxus, in the browser or the system's
webview. A smiley, the logo of smileyface, is always over the app, pulsing and
twinkling now and then. The tester drags it anywhere in the window; a click
takes a screenshot of the window, which zooms into a dialog in its middle, to
draw on beside the message, typed or dictated.

As the app opens, an intro in the middle of the window, over the dimmed app,
says what the smiley does, "Click the smiley to share feedback with your team,
directly on smileyface.dev.", with "Don't show again" and Got it: once each
time the app starts, on the web once a session of the tab, until the tester
ticks it. Where the tester drags the smiley stays for the next time; away from
its corner, a badge at its bottom right puts it back. Beside the screenshot the
message is as high as it, with the microphone and what went wrong or that it
listens at its foot.

It speaks the language of the page, English, German or Turkish, and is light or
dark as the device is, in the colors of smileyface: those of
smileyface-feedback-web.

## Use

Cargo takes the crate from the repository at its tag, with the script of
smileyface-feedback-web that the crate brings into the page:

```toml
[dependencies]
smileyface-feedback-dioxus = { git = "https://github.com/balim-eu/smileyface-feedback", tag = "0.6.0" }
```

Put it where it lives as long as the app, e.g. in the layout of the router,
which knows the route:

```rust
use smileyface_feedback_dioxus::{SmileyfaceFeedback, SmileyfaceFeedbackUser};

rsx! {
    SmileyfaceFeedback {
        url: "https://feedback.example.com/shop?token=…",
        stage: "staging",
        app_version: env!("CARGO_PKG_VERSION"),
        route: use_route::<Route>().to_string(),
        locale: "de",
    }
    Outlet::<Route> {}
}
```

| Property       | Default                                                                                     |
| -------------- | ------------------------------------------------------------------------------------------- |
| `url`          | required: where the feedback is posted                                                      |
| `stage`        | `staging`                                                                                   |
| `app_version`  | empty                                                                                       |
| `build_number` | empty                                                                                       |
| `route`        | the page's path, which only the web changes: the route of the router                        |
| `user`         | none: `SmileyfaceFeedbackUser { id, email }` of the signed-in user                          |
| `locale`       | the `lang` of the page: the language of the texts and to dictate in                         |
| `texts`        | the language's: `SmileyfaceFeedbackTexts { title: …, ..SmileyfaceFeedbackTexts::german() }` |
| `intro`        | true: the intro as the app opens; false leaves it out                                       |
| `enable_login` | false: Anonymous; true: testers sign in with their account of smileyface                    |

It posts what every package of smileyface-feedback posts, with `platform` the
one the app was built for: `web`, `macos`, `windows`, `linux`, `ios` or
`android`. See [the repository's README](../README.md). The feedback URL
answers with `Access-Control-Allow-Origin`, `*` for the desktop and the phones,
whose pages have origins of their own.

The screenshot is the page drawn from its DOM, and dictation is the Web Speech
API of the webview, which only some have: see smileyface-feedback-web.

## Verify

```sh
cargo fmt --check
cargo clippy --all-targets -- -D warnings
cargo test
```
