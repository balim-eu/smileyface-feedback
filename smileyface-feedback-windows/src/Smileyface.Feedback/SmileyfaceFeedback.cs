using Microsoft.UI.Xaml;

namespace Smileyface.Feedback;

/// <summary>What the feedback of a window sends, and where to.</summary>
public sealed class SmileyfaceFeedbackOptions
{
    /// <summary>
    /// Where the feedback is posted. Without one, null, the feedback is there all the same, and sending it fails.
    /// </summary>
    public required Uri? Url { get; init; }

    /// <summary>The stage of the app, e.g. staging.</summary>
    public string Stage { get; init; } = "staging";

    /// <summary>Where in the app the tester is, if the app tells.</summary>
    public Func<string?>? Route { get; init; }

    /// <summary>The signed-in user, if any.</summary>
    public Func<SmileyfaceFeedbackUser?>? User { get; init; }

    /// <summary>
    /// What the feedback says: the texts built in for the app's language, <c>CultureInfo.CurrentUICulture</c>,
    /// English, German or Turkish, unless given.
    /// </summary>
    public SmileyfaceFeedbackTexts? Texts { get; init; }

    /// <summary>
    /// Whether the intro shows beside the smiley as the app opens, once each time it starts, until the tester ticks
    /// "Don't show again".
    /// </summary>
    public bool Intro { get; init; } = true;

    /// <summary>
    /// Whether testers sign in with their account of smileyface, by a code that the smileyface api of the URL's origin
    /// emails: the dialog shows who sends the feedback, Sign in and Sign out, and the feedback goes with the account's
    /// access token. False unless given: it shows Anonymous.
    /// </summary>
    public bool EnableLogin { get; init; }
}

/// <summary>Lets testers send feedback on what a window shows.</summary>
public static class SmileyfaceFeedback
{
    /// <summary>
    /// Puts a smiley over the content of <paramref name="window"/>, pulsing and twinkling now and then, which the
    /// tester drags anywhere in the window; a click zooms a screenshot of the window into a dialog in its middle. The
    /// tester draws on the screenshot, writes or dictates what should be different and sends both to the URL of
    /// <paramref name="options"/> as multipart/form-data. Escape and a click beside it close it, Ctrl+Enter sends.
    /// Call it once the window has its content, e.g. before it is activated.
    /// </summary>
    public static void Attach(Window window, SmileyfaceFeedbackOptions options)
    {
        ArgumentNullException.ThrowIfNull(window);
        ArgumentNullException.ThrowIfNull(options);
        if (window.Content is not FrameworkElement content)
        {
            throw new InvalidOperationException("The window has no content to give feedback on.");
        }
        window.Content = null;
        window.Content = new FeedbackHost(content, options);
    }
}
