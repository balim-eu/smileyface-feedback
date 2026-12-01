#if os(macOS)
/// What the feedback says: `english`, `german`, `turkish` or the app's own.
public struct SmileyfaceFeedbackTexts: Sendable, Equatable {
    /// The title of the dialog, and of the smiley while the pointer is on it.
    public var title: String
    /// The button that closes the dialog without sending.
    public var cancel: String
    /// The button that sends the feedback.
    public var send: String
    /// The send button while it sends.
    public var sending: String
    /// The placeholder of the message.
    public var message: String
    /// What the screenshot says until the tester draws on it.
    public var hint: String
    /// The button that takes the last line back.
    public var undo: String
    /// The microphone button, for VoiceOver.
    public var dictate: String
    /// The microphone button while it listens, for VoiceOver.
    public var stopDictating: String
    /// What the dialog says while it listens.
    public var listening: String
    /// What the dialog says when there is no speech recognition.
    public var speechUnavailable: String
    /// What the dialog says when sending failed.
    public var failed: String
    /// The smiley, for VoiceOver.
    public var open: String
    /// The close button of the dialog, for VoiceOver.
    public var close: String
    /// The badge at the bottom right of the smiley that puts it back into its corner.
    public var reset: String
    /// The title of the intro beside the smiley.
    public var smileyTitle: String
    /// What the intro beside the smiley says.
    public var smileyBody: String
    /// The checkbox of the intro that keeps it away from then on.
    public var dontShowAgain: String
    /// The button that closes the intro.
    public var gotIt: String
    /// Who sends the feedback without an account signed in.
    public var anonymous: String
    /// The button that opens the sign-in, with `enableLogin`, and that signs in with the code.
    public var signIn: String
    /// The button that signs the account out.
    public var signOut: String
    /// What the sign-in says first.
    public var signInTitle: String
    /// The placeholder of the email.
    public var email: String
    /// The button that emails the code.
    public var sendCode: String
    /// What the sign-in says once the code went out.
    public var codeSent: String
    /// The placeholder of the code.
    public var code: String
    /// What the sign-in says when no account of smileyface has the email.
    public var noAccount: String
    /// What the sign-in says when the code is wrong or too old.
    public var wrongCode: String
    /// What the sign-in says when the account is none of the project's members, nor on the team.
    public var notMember: String
    /// What the sign-in says after too many codes or tries for now.
    public var tooMany: String
    /// What the sign-in says when it failed otherwise.
    public var signInFailed: String

    public init(
        title: String = "Feedback",
        cancel: String = "Cancel",
        send: String = "Send",
        sending: String = "Sending…",
        message: String = "What should be different?",
        hint: String = "Draw on the screenshot",
        undo: String = "Undo",
        dictate: String = "Dictate",
        stopDictating: String = "Stop dictating",
        listening: String = "Listening…",
        speechUnavailable: String = "Speech recognition is not available.",
        failed: String = "It could not be sent. Try again.",
        open: String = "Send feedback",
        close: String = "Close",
        reset: String = "Back to the corner",
        smileyTitle: String = "Feedback, one click away",
        smileyBody: String = "Click the smiley to share feedback with your team, directly on smileyface.dev.",
        dontShowAgain: String = "Don't show again",
        gotIt: String = "Got it",
        anonymous: String = "Anonymous",
        signIn: String = "Sign in",
        signOut: String = "Sign out",
        signInTitle: String = "Sign in with your smileyface account",
        email: String = "Email",
        sendCode: String = "Send code",
        codeSent: String = "Enter the code we emailed you.",
        code: String = "Code",
        noAccount: String = "There is no smileyface account with this email.",
        wrongCode: String = "The code is wrong or has expired.",
        notMember: String = "This account isn't part of this project. Ask the team to add you.",
        tooMany: String = "Too many tries. Wait a few minutes, then try again.",
        signInFailed: String = "Signing in failed. Try again."
    ) {
        self.title = title
        self.cancel = cancel
        self.send = send
        self.sending = sending
        self.message = message
        self.hint = hint
        self.undo = undo
        self.dictate = dictate
        self.stopDictating = stopDictating
        self.listening = listening
        self.speechUnavailable = speechUnavailable
        self.failed = failed
        self.open = open
        self.close = close
        self.reset = reset
        self.smileyTitle = smileyTitle
        self.smileyBody = smileyBody
        self.dontShowAgain = dontShowAgain
        self.gotIt = gotIt
        self.anonymous = anonymous
        self.signIn = signIn
        self.signOut = signOut
        self.signInTitle = signInTitle
        self.email = email
        self.sendCode = sendCode
        self.codeSent = codeSent
        self.code = code
        self.noAccount = noAccount
        self.wrongCode = wrongCode
        self.notMember = notMember
        self.tooMany = tooMany
        self.signInFailed = signInFailed
    }

    /// English, the texts of every language but German and Turkish.
    public static let english = SmileyfaceFeedbackTexts()

    /// German, smileyface's informal du.
    public static let german = SmileyfaceFeedbackTexts(
        title: "Feedback",
        cancel: "Abbrechen",
        send: "Senden",
        sending: "Wird gesendet…",
        message: "Was soll anders sein?",
        hint: "Zeichne auf den Screenshot",
        undo: "Rückgängig",
        dictate: "Diktieren",
        stopDictating: "Diktat beenden",
        listening: "Hört zu…",
        speechUnavailable: "Spracherkennung ist nicht verfügbar.",
        failed: "Es konnte nicht gesendet werden. Versuch es noch mal.",
        open: "Feedback senden",
        close: "Schließen",
        reset: "Zurück in die Ecke",
        smileyTitle: "Feedback mit einem Klick",
        smileyBody: "Klick auf den Smiley und teile Feedback mit deinem Team, direkt auf smileyface.dev.",
        dontShowAgain: "Nicht mehr anzeigen",
        gotIt: "Verstanden",
        anonymous: "Anonym",
        signIn: "Anmelden",
        signOut: "Abmelden",
        signInTitle: "Mit deinem smileyface-Konto anmelden",
        email: "E-Mail",
        sendCode: "Code senden",
        codeSent: "Gib den Code ein, den wir dir gemailt haben.",
        code: "Code",
        noAccount: "Zu dieser E-Mail gibt es kein smileyface-Konto.",
        wrongCode: "Der Code ist falsch oder abgelaufen.",
        notMember: "Dieses Konto gehört nicht zu diesem Projekt. Bitte das Team, dich hinzuzufügen.",
        tooMany: "Zu viele Versuche. Warte ein paar Minuten und versuch es dann noch einmal.",
        signInFailed: "Die Anmeldung hat nicht geklappt. Versuch es noch einmal."
    )

    /// Turkish, smileyface's informal sen.
    public static let turkish = SmileyfaceFeedbackTexts(
        title: "Geri bildirim",
        cancel: "İptal",
        send: "Gönder",
        sending: "Gönderiliyor…",
        message: "Ne farklı olmalı?",
        hint: "Ekran görüntüsünün üzerine çiz",
        undo: "Geri al",
        dictate: "Dikte et",
        stopDictating: "Dikteyi durdur",
        listening: "Dinleniyor…",
        speechUnavailable: "Konuşma tanıma kullanılamıyor.",
        failed: "Gönderilemedi. Tekrar dene.",
        open: "Geri bildirim gönder",
        close: "Kapat",
        reset: "Köşeye geri",
        smileyTitle: "Tek tıkla geri bildirim",
        smileyBody: "Gülen yüze tıkla, geri bildirimini doğrudan smileyface.dev'de ekibinle paylaş.",
        dontShowAgain: "Bir daha gösterme",
        gotIt: "Anladım",
        anonymous: "Anonim",
        signIn: "Giriş yap",
        signOut: "Çıkış yap",
        signInTitle: "smileyface hesabınla giriş yap",
        email: "E-posta",
        sendCode: "Kod gönder",
        codeSent: "Sana e-postayla gönderdiğimiz kodu gir.",
        code: "Kod",
        noAccount: "Bu e-postayla bir smileyface hesabı yok.",
        wrongCode: "Kod yanlış ya da süresi dolmuş.",
        notMember: "Bu hesap bu projeye dahil değil. Ekibe seni eklemesini söyle.",
        tooMany: "Çok fazla deneme. Birkaç dakika bekle, sonra tekrar dene.",
        signInFailed: "Giriş yapılamadı. Tekrar dene."
    )

    /// The texts built in for a language, e.g. `de-AT` or `tr`: by its first subtag, English for any other.
    public static func forLanguage(_ language: String) -> SmileyfaceFeedbackTexts {
        switch language.split(whereSeparator: { $0 == "-" || $0 == "_" }).first?.lowercased() {
        case "de": german
        case "tr": turkish
        default: english
        }
    }
}
#endif
