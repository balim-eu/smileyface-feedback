# Smileyface.Feedback

The feedback of testers for Windows apps in WinUI 3, native: a smiley, the logo
of smileyface, is always over the window, pulsing and twinkling now and then.
The tester drags it anywhere in the window; a click zooms a screenshot of the
window into a dialog in its middle, with the screenshot to draw on beside the
message, typed or dictated. Escape or a click beside it closes it, Ctrl+Enter
sends both to the feedback URL.

As the app opens, an intro in the middle of the window, over the dimmed app,
says what the smiley does, "Click the smiley to share feedback with your team,
directly on smileyface.dev.", with "Don't show again" and Got it: once each
time the app starts, until the tester ticks it. Where the tester drags the
smiley stays for the next time; away from its corner, a badge at its bottom
right puts it back. Beside the screenshot the message is as high as it, with
the microphone and what went wrong or that it listens at its foot.

It looks like smileyface, apart from the app's theme, light or dark as the
app's theme is, which follows the device: light is ink #141414 on cream
#FBFAF6 with white cards and line #E4DFD2, dark #EDEDEF on ink #0A0A0B with
cards #111113 and line #232326, the yellow #FFC93C of the smiley in both, with
Bricolage Grotesque and Figtree, which the library brings with their licenses
in `licenses/`. The smiley and the intro switch with the theme at once, the
dialog the next time it opens.

It speaks the app's language, `CultureInfo.CurrentUICulture`: English, German
and Turkish are built in, `SmileyfaceFeedbackTexts.English`, `German` and
`Turkish`, and `SmileyfaceFeedbackTexts.ForLanguage("de-AT")` gives the one of
a language, English for any other.

| Project                                | What it is                                                                                                                                |
| -------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `src/Smileyface.Feedback`              | the smiley and the dialog, WinUI 3 in code without XAML pages, which builds on Windows                                                    |
| `src/Smileyface.Feedback.Core`         | the report and sending it, the screenshot with its lines as a PNG, and where the smiley and the dialog go, on every platform .NET runs on |
| `tests/Smileyface.Feedback.Core.Tests` | the tests of the Core, xUnit v3                                                                                                           |

## Use

An app references `Smileyface.Feedback.csproj` from a clone of the repository
at its tag, e.g. `git clone --depth 1 --branch 0.6.0
https://github.com/balim-eu/smileyface-feedback .smileyface-feedback/0.6.0`,
where testers use it, e.g. in development and staging:

```xml
<ItemGroup Condition="'$(Stage)' != 'production'">
  <ProjectReference Include="..\..\.smileyface-feedback\0.6.0\smileyface-feedback-windows\src\Smileyface.Feedback\Smileyface.Feedback.csproj" />
</ItemGroup>
```

and attaches it to the window once it has its content:

```csharp
using Smileyface.Feedback;

var window = new MainWindow();
SmileyfaceFeedback.Attach(window, new SmileyfaceFeedbackOptions
{
    Url = new Uri("https://feedback.example.com/shop"),
    Stage = "staging",
    Route = () => navigation.Route,
    User = () => session.User is { } user ? new SmileyfaceFeedbackUser(user.Id, user.Email) : null,
});
window.Activate();
```

| Option        | Default                                                                                            |
| ------------- | -------------------------------------------------------------------------------------------------- |
| `Url`         | required: where the feedback is posted                                                             |
| `Stage`       | `staging`                                                                                          |
| `Route`       | none: where in the app the tester is                                                               |
| `User`        | none: the signed-in user                                                                           |
| `Texts`       | the language's: `new SmileyfaceFeedbackTexts { Title = …, Send = … }`, left-out properties English |
| `Intro`       | true: the intro as the app opens; false leaves it out                                              |
| `EnableLogin` | false: Anonymous; true: testers sign in with their account of smileyface                           |

It posts what every package of smileyface-feedback posts, with `platform`
`windows`: see [the repository's README](../README.md). Dictation needs the
microphone, `<DeviceCapability Name="microphone" />` in `Package.appxmanifest`
of a packaged app, and online speech recognition in the privacy settings of
Windows.

## Verify

```sh
dotnet format Smileyface.Feedback.slnx --verify-no-changes
dotnet build Smileyface.Feedback.slnx -warnaserror   # on Windows
dotnet test --project tests/Smileyface.Feedback.Core.Tests
```

On a Mac or Linux the Core builds and tests as everywhere; the WinUI project
compiles with `EnableWindowsTargeting=true dotnet build
src/Smileyface.Feedback/Smileyface.Feedback.csproj -p:Platform=x64
-p:AppxGeneratePriEnabled=false`, which skips the resources only Windows makes.
