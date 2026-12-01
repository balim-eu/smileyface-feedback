namespace Smileyface.Feedback;

/// <summary>The signed-in user the feedback names.</summary>
/// <param name="Id">The user's ID.</param>
/// <param name="Email">The user's email address.</param>
public sealed record SmileyfaceFeedbackUser(string? Id = null, string? Email = null);

/// <summary>
/// What the feedback says: <see cref="English"/>, <see cref="German"/>, <see cref="Turkish"/> or the app's own; the
/// properties left out are English.
/// </summary>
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

    /// <summary>The badge at the bottom right of the smiley that puts it back into its corner.</summary>
    public string Reset { get; init; } = "Back to the corner";

    /// <summary>The title of the intro beside the smiley.</summary>
    public string SmileyTitle { get; init; } = "Feedback, one click away";

    /// <summary>What the intro beside the smiley says.</summary>
    public string SmileyBody { get; init; } =
        "Click the smiley to share feedback with your team, directly on smileyface.dev.";

    /// <summary>The checkbox of the intro that keeps it away from then on.</summary>
    public string DontShowAgain { get; init; } = "Don't show again";

    /// <summary>The button that closes the intro.</summary>
    public string GotIt { get; init; } = "Got it";

    /// <summary>Who sends the feedback without an account signed in.</summary>
    public string Anonymous { get; init; } = "Anonymous";

    /// <summary>The button that opens the sign-in, with <c>EnableLogin</c>, and that signs in with the code.</summary>
    public string SignIn { get; init; } = "Sign in";

    /// <summary>The button that signs the account out.</summary>
    public string SignOut { get; init; } = "Sign out";

    /// <summary>What the sign-in says first.</summary>
    public string SignInTitle { get; init; } = "Sign in with your smileyface account";

    /// <summary>The placeholder of the email.</summary>
    public string Email { get; init; } = "Email";

    /// <summary>The button that emails the code.</summary>
    public string SendCode { get; init; } = "Send code";

    /// <summary>What the sign-in says once the code went out.</summary>
    public string CodeSent { get; init; } = "Enter the code we emailed you.";

    /// <summary>The placeholder of the code.</summary>
    public string Code { get; init; } = "Code";

    /// <summary>What the sign-in says when no account of smileyface has the email.</summary>
    public string NoAccount { get; init; } = "There is no smileyface account with this email.";

    /// <summary>What the sign-in says when the code is wrong or too old.</summary>
    public string WrongCode { get; init; } = "The code is wrong or has expired.";

    /// <summary>What the sign-in says when the account is none of the project's members, nor on the team.</summary>
    public string NotMember { get; init; } = "This account isn't part of this project. Ask the team to add you.";

    /// <summary>What the sign-in says after too many codes or tries for now.</summary>
    public string TooMany { get; init; } = "Too many tries. Wait a few minutes, then try again.";

    /// <summary>What the sign-in says when it failed otherwise.</summary>
    public string SignInFailed { get; init; } = "Signing in failed. Try again.";

    /// <summary>English, the texts of every language but German and Turkish.</summary>
    public static SmileyfaceFeedbackTexts English { get; } = new();

    /// <summary>German, smileyface's informal du.</summary>
    public static SmileyfaceFeedbackTexts German { get; } = new()
    {
        Title = "Feedback",
        Cancel = "Abbrechen",
        Send = "Senden",
        Sending = "Wird gesendet…",
        Message = "Was soll anders sein?",
        Hint = "Zeichne auf den Screenshot",
        Undo = "Rückgängig",
        Dictate = "Diktieren",
        StopDictating = "Diktat beenden",
        Listening = "Hört zu…",
        SpeechUnavailable = "Spracherkennung ist nicht verfügbar.",
        Failed = "Es konnte nicht gesendet werden. Versuch es noch mal.",
        Open = "Feedback senden",
        Close = "Schließen",
        Reset = "Zurück in die Ecke",
        SmileyTitle = "Feedback mit einem Klick",
        SmileyBody = "Klick auf den Smiley und teile Feedback mit deinem Team, direkt auf smileyface.dev.",
        DontShowAgain = "Nicht mehr anzeigen",
        GotIt = "Verstanden",
        Anonymous = "Anonym",
        SignIn = "Anmelden",
        SignOut = "Abmelden",
        SignInTitle = "Mit deinem smileyface-Konto anmelden",
        Email = "E-Mail",
        SendCode = "Code senden",
        CodeSent = "Gib den Code ein, den wir dir gemailt haben.",
        Code = "Code",
        NoAccount = "Zu dieser E-Mail gibt es kein smileyface-Konto.",
        WrongCode = "Der Code ist falsch oder abgelaufen.",
        NotMember = "Dieses Konto gehört nicht zu diesem Projekt. Bitte das Team, dich hinzuzufügen.",
        TooMany = "Zu viele Versuche. Warte ein paar Minuten und versuch es dann noch einmal.",
        SignInFailed = "Die Anmeldung hat nicht geklappt. Versuch es noch einmal.",
    };

    /// <summary>Turkish, smileyface's informal sen.</summary>
    public static SmileyfaceFeedbackTexts Turkish { get; } = new()
    {
        Title = "Geri bildirim",
        Cancel = "İptal",
        Send = "Gönder",
        Sending = "Gönderiliyor…",
        Message = "Ne farklı olmalı?",
        Hint = "Ekran görüntüsünün üzerine çiz",
        Undo = "Geri al",
        Dictate = "Dikte et",
        StopDictating = "Dikteyi durdur",
        Listening = "Dinleniyor…",
        SpeechUnavailable = "Konuşma tanıma kullanılamıyor.",
        Failed = "Gönderilemedi. Tekrar dene.",
        Open = "Geri bildirim gönder",
        Close = "Kapat",
        Reset = "Köşeye geri",
        SmileyTitle = "Tek tıkla geri bildirim",
        SmileyBody = "Gülen yüze tıkla, geri bildirimini doğrudan smileyface.dev'de ekibinle paylaş.",
        DontShowAgain = "Bir daha gösterme",
        GotIt = "Anladım",
        Anonymous = "Anonim",
        SignIn = "Giriş yap",
        SignOut = "Çıkış yap",
        SignInTitle = "smileyface hesabınla giriş yap",
        Email = "E-posta",
        SendCode = "Kod gönder",
        CodeSent = "Sana e-postayla gönderdiğimiz kodu gir.",
        Code = "Kod",
        NoAccount = "Bu e-postayla bir smileyface hesabı yok.",
        WrongCode = "Kod yanlış ya da süresi dolmuş.",
        NotMember = "Bu hesap bu projeye dahil değil. Ekibe seni eklemesini söyle.",
        TooMany = "Çok fazla deneme. Birkaç dakika bekle, sonra tekrar dene.",
        SignInFailed = "Giriş yapılamadı. Tekrar dene.",
    };

    /// <summary>
    /// The texts built in for a language, e.g. <c>de-AT</c> or <c>tr</c>: by its first subtag, English for any other.
    /// </summary>
    public static SmileyfaceFeedbackTexts ForLanguage(string language) =>
        language.Split('-', '_')[0].ToLowerInvariant() switch
        {
            "de" => German,
            "tr" => Turkish,
            _ => English,
        };
}
