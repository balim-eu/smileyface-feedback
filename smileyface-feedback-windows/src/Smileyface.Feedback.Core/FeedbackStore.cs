using System.Text.Json;

namespace Smileyface.Feedback;

/// <summary>
/// What the feedback keeps for the app in a file of its own: where the tester put the smiley, whether the intro is to
/// show and the account signed in. Whatever goes wrong with the file, nothing is kept: the smiley starts in its corner,
/// the intro shows as if for the first time and nobody stays signed in.
/// </summary>
/// <param name="path">The file, e.g. of <see cref="ForApp"/>.</param>
public sealed class FeedbackStore(string path)
{
    /// <summary>Whether the intro showed since the app started: it shows as the app opens, not with every window.</summary>
    private static bool _introShown;

    private sealed record State(double X = 1, double Y = 1, bool IntroHidden = false, AccountSession? Account = null);

    /// <summary>The store of the app: its file in the local app data of the user, named after the app.</summary>
    public static FeedbackStore ForApp()
    {
        var app = Path.GetFileNameWithoutExtension(Environment.ProcessPath) ?? "app";
        return new FeedbackStore(Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "Smileyface.Feedback",
            $"{app}.json"));
    }

    /// <summary>Where the tester put the smiley, the corner unless they moved it.</summary>
    public SmileyPlace Position
    {
        get
        {
            var state = Read();
            return state.X is >= 0 and <= 1 && state.Y is >= 0 and <= 1
                ? new SmileyPlace(state.X, state.Y)
                : SmileyPlace.Corner;
        }
        set => Write(Read() with { X = value.X, Y = value.Y });
    }

    /// <summary>
    /// Whether the intro is to show as the app opens: until the tester ticks "Don't show again", once each time the
    /// app starts.
    /// </summary>
    public bool IntroDue => !_introShown && !Read().IntroHidden;

    /// <summary>The intro showed since the app started.</summary>
    public static void MarkIntroShown() => _introShown = true;

    /// <summary>The tester ticked "Don't show again".</summary>
    public void HideIntro() => Write(Read() with { IntroHidden = true });

    /// <summary>The account signed in, with <c>EnableLogin</c>; null to sign it out.</summary>
    public AccountSession? Account
    {
        get
        {
            var account = Read().Account;
            if (account is not null && string.IsNullOrEmpty(account.Token))
            {
                // A whole session of smileyface that a build of 0.4.0 before the feedback token kept: it goes.
                Write(Read() with { Account = null });
                return null;
            }
            return account;
        }
        set => Write(Read() with { Account = value });
    }

    /// <summary>The intro as if the app just started, for tests.</summary>
    public static void ResetLaunch() => _introShown = false;

    private State Read()
    {
        try
        {
            return File.Exists(path) ? JsonSerializer.Deserialize<State>(File.ReadAllText(path)) ?? new State() : new State();
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException or JsonException)
        {
            return new State();
        }
    }

    private void Write(State state)
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(path)!);
            File.WriteAllText(path, JsonSerializer.Serialize(state));
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
        {
            // Nothing kept: the smiley starts in its corner, the intro shows again.
        }
    }
}
