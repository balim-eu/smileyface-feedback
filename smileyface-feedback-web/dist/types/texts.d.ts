/** What the feedback says: the texts of the app's language unless given. */
export interface SmileyfaceFeedbackTexts {
    /** The title of the dialog, and of the smiley while the pointer is on it. */
    title: string;
    /** The button that closes the dialog without sending. */
    cancel: string;
    /** The button that sends the feedback. */
    send: string;
    /** The send button while it sends. */
    sending: string;
    /** The placeholder of the message field. */
    message: string;
    /** What the screenshot says until the tester draws on it. */
    hint: string;
    /** The button that takes the last line back. */
    undo: string;
    /** The microphone button, for screen readers. */
    dictate: string;
    /** The microphone button while it listens, for screen readers. */
    stopDictating: string;
    /** What the dialog says while it listens. */
    listening: string;
    /** What the dialog says when the browser has no speech recognition, or does not allow it. */
    speechUnavailable: string;
    /** What the dialog says when sending failed. */
    failed: string;
    /** The smiley, for screen readers. */
    open: string;
    /** The close button of the dialog, for screen readers. */
    close: string;
    /** The badge at the bottom right of the smiley that puts it back into its corner. */
    reset: string;
    /** The title of the intro, which shows as the page opens. */
    smileyTitle: string;
    /** What the intro says. */
    smileyBody: string;
    /** The checkbox of the intro that keeps it away from then on. */
    dontShowAgain: string;
    /** The button that closes the intro. */
    gotIt: string;
    /** Who sends the feedback without an account signed in. */
    anonymous: string;
    /** The button that opens the sign-in, with `enableLogin`, and that signs in with the code. */
    signIn: string;
    /** The button that signs the account out. */
    signOut: string;
    /** What the sign-in says first. */
    signInTitle: string;
    /** The placeholder of the email. */
    email: string;
    /** The button that emails the code. */
    sendCode: string;
    /** What the sign-in says once the code went out. */
    codeSent: string;
    /** The placeholder of the code. */
    code: string;
    /** What the sign-in says when no account of smileyface has the email. */
    noAccount: string;
    /** What the sign-in says when the code is wrong or too old. */
    wrongCode: string;
    /** What the sign-in says when the account is none of the project's members, nor on the team. */
    notMember: string;
    /** What the sign-in says after too many codes or tries for now. */
    tooMany: string;
    /** What the sign-in says when it failed otherwise. */
    signInFailed: string;
}
/** English, the texts of every language but German and Turkish. */
export declare const englishTexts: SmileyfaceFeedbackTexts;
/** German, smileyface's informal du. */
export declare const germanTexts: SmileyfaceFeedbackTexts;
/** Turkish, smileyface's informal sen. */
export declare const turkishTexts: SmileyfaceFeedbackTexts;
/** The texts built in for a language, e.g. `de-AT` or `tr`: by its first subtag, English for any other. */
export declare function textsForLanguage(language: string): SmileyfaceFeedbackTexts;
