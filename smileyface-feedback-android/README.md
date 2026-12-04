# smileyface-feedback-android

The feedback of testers for Android apps in Jetpack Compose, native: a shake of
the device takes a screenshot of the app, which shrinks into the feedback page
over it. The tester draws on it, writes or dictates what should be different
and sends both to the feedback URL. Cancel and back zoom the screenshot back
out into the app.

As the app opens, an intro in the middle of the screen, over the dimmed app,
says it in a line, "Shake your device to share feedback with your team,
directly on smileyface.dev.", with "Don't show again" and Got it: once each
time the app starts, until the tester ticks it.

It looks like smileyface, apart from the app's theme, light or dark as the
device is: light is ink #141414 on cream #FBFAF6 with white cards and line
#E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and line #232326, the
yellow #FFC93C of the smiley in both, with Bricolage Grotesque and Figtree,
which the library brings with their licenses in `licenses/`.

It speaks the app's language, the locale of its configuration, which follows
the app's own language too: English, German and Turkish are built in,
`SmileyfaceFeedbackTexts.English`, `German` and `Turkish`, and
`SmileyfaceFeedbackTexts.forLanguage("de-AT")` gives the one of a language,
English for any other.

## Use

The library is a Gradle build of its own, `dev.smileyface:smileyface-feedback-android`,
which an app includes from a clone of the repository at its tag, e.g. in
`settings.gradle.kts`:

```kotlin
val feedback = file(".gradle/smileyface-feedback/0.6.0")
if (!feedback.exists()) {
    providers.exec {
        commandLine("git", "clone", "--quiet", "--depth", "1", "--branch", "0.6.0",
            "https://github.com/balim-eu/smileyface-feedback", feedback.path)
    }.result.get()
}
includeBuild(feedback.resolve("smileyface-feedback-android"))
```

and depends on it where testers use it, e.g. in development and staging:

```kotlin
dependencies {
    "stagingImplementation"("dev.smileyface:smileyface-feedback-android:0.6.0")
}
```

Put it around the app's content:

```kotlin
setContent {
    SmileyfaceFeedback(
        url = BuildConfig.FEEDBACK_URL,
        stage = "staging",
        route = { navigator.route },
        user = { session.user?.let { SmileyfaceFeedbackUser(id = it.id, email = it.email) } },
    ) {
        App()
    }
}
```

| Parameter     | Default                                                                                 |
| ------------- | --------------------------------------------------------------------------------------- |
| `url`         | required: where the feedback is posted                                                  |
| `stage`       | `staging`                                                                               |
| `route`       | none: where in the app the tester is                                                    |
| `user`        | none: the signed-in user                                                                |
| `texts`       | the language's: `SmileyfaceFeedbackTexts(title = …, send = …)`, left-out fields English |
| `intro`       | true: the intro as the app opens; false leaves it out                                   |
| `enableLogin` | false: Anonymous; true: testers sign in with their account of smileyface                |
| `shakes`      | none: what opens it besides shaking the device                                          |

It posts what every package of smileyface-feedback posts, with `platform`
`android`: see [the repository's README](../README.md). Its manifest brings the
permissions it needs, `INTERNET` and `RECORD_AUDIO`, which it asks for on the
first dictation, and the query of the speech recognition.

## Verify

```sh
./gradlew spotlessCheck lintDebug testDebugUnitTest
```
