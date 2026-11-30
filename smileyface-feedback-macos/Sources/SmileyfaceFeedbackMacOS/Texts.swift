#if os(macOS)
/// What the feedback says, English unless given.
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
        smileyBody: String =
            "Click the smiley in any window to tell us what should be different: draw on a screenshot, then write or "
            + "say it. Drag it anywhere; the arrow at its bottom right puts it back.",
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
        self.open = open
        self.close = close
        self.reset = reset
        self.smileyTitle = smileyTitle
        self.smileyBody = smileyBody
        self.dontShowAgain = dontShowAgain
        self.gotIt = gotIt
    }
}
#endif
