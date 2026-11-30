namespace Smileyface.Feedback;

/// <summary>The signed-in user the feedback names.</summary>
/// <param name="Id">The user's ID.</param>
/// <param name="Email">The user's email address.</param>
public sealed record SmileyfaceFeedbackUser(string? Id = null, string? Email = null);

/// <summary>What the feedback says, English unless given.</summary>
public sealed record SmileyfaceFeedbackTexts
{
    /// <summary>The title of the dialog, and of the smiley while the pointer is on it.</summary>
    public string Title { get; init; } = "Feedback";

    /// <summary>The button that closes the dialog without sending.</summary>
    public string Cancel { get; init; } = "Cancel";

    /// <summary>The button that sends the feedback.</summary>
    public string Send { get; init; } = "Send";

    /// <summary>The send button while it sends.</summary>
    public string Sending { get; init; } = "Sending…";

    /// <summary>The placeholder of the message.</summary>
    public string Message { get; init; } = "What should be different?";

    /// <summary>What the screenshot says until the tester draws on it.</summary>
    public string Hint { get; init; } = "Draw on the screenshot";

    /// <summary>The button that takes the last line back.</summary>
    public string Undo { get; init; } = "Undo";

    /// <summary>The microphone button, for screen readers.</summary>
    public string Dictate { get; init; } = "Dictate";

    /// <summary>The microphone button while it listens, for screen readers.</summary>
    public string StopDictating { get; init; } = "Stop dictating";

    /// <summary>What the dialog says while it listens.</summary>
    public string Listening { get; init; } = "Listening…";

    /// <summary>What the dialog says when there is no speech recognition.</summary>
    public string SpeechUnavailable { get; init; } = "Speech recognition is not available.";

    /// <summary>What the dialog says when sending failed.</summary>
    public string Failed { get; init; } = "It could not be sent. Try again.";

    /// <summary>The smiley, for screen readers.</summary>
    public string Open { get; init; } = "Send feedback";

    /// <summary>The close button of the dialog, for screen readers.</summary>
    public string Close { get; init; } = "Close";
}
