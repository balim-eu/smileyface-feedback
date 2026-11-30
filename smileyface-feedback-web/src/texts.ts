/** What the feedback says, English unless given. */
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

export const englishTexts: SmileyfaceFeedbackTexts = {
	title: 'Feedback',
	cancel: 'Cancel',
	send: 'Send',
	sending: 'Sending…',
	message: 'What should be different?',
	hint: 'Draw on the screenshot',
	undo: 'Undo',
	dictate: 'Dictate',
	stopDictating: 'Stop dictating',
	listening: 'Listening…',
	speechUnavailable: 'Speech recognition is not available.',
	failed: 'It could not be sent. Try again.',
	open: 'Send feedback',
	close: 'Close',
	reset: 'Back to the corner',
	smileyTitle: 'Feedback, one click away',
	smileyBody:
		'Click the smiley on any page to tell us what should be different: draw on a screenshot, then write or say it. Drag it anywhere; the arrow at its bottom right puts it back.',
	dontShowAgain: "Don't show again",
	gotIt: 'Got it',
	anonymous: 'Anonymous',
	signIn: 'Sign in',
	signOut: 'Sign out',
	signInTitle: 'Sign in with your smileyface account',
	email: 'Email',
	sendCode: 'Send code',
	codeSent: 'Enter the code we emailed you.',
	code: 'Code',
	noAccount: 'There is no smileyface account with this email.',
	wrongCode: 'The code is wrong or has expired.',
	notMember: "This account isn't part of this project. Ask the team to add you.",
	tooMany: 'Too many tries. Wait a few minutes, then try again.',
	signInFailed: 'Signing in failed. Try again.'
};
