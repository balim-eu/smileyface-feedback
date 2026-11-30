#if os(iOS)
/// What the feedback says, English unless given.
public struct SmileyfaceFeedbackTexts: Sendable, Equatable {
    /// The title of the page.
    public var title: String
    /// The button that closes the page without sending.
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
    /// What the page says while it listens.
    public var listening: String
    /// What the page says when there is no speech recognition.
    public var speechUnavailable: String
    /// What the page says when sending failed.
    public var failed: String
    /// The title of the intro, which shows as the app opens.
    public var shakeTitle: String
    /// What the intro says.
    public var shakeBody: String
    /// The checkbox of the intro that keeps it away from then on.
    public var dontShowAgain: String
    /// The button that closes the intro.
    public var gotIt: String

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
        shakeTitle: String = "Shake it",
        shakeBody: String =
            "Shake your device on any screen to tell us what should be different: draw on a screenshot, then write "
            + "or say it.",
        dontShowAgain: String = "Don't show again",
        gotIt: String = "Got it"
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
        self.shakeTitle = shakeTitle
        self.shakeBody = shakeBody
        self.dontShowAgain = dontShowAgain
        self.gotIt = gotIt
    }
}
#endif
