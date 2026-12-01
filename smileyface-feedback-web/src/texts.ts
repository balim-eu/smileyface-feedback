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
	smileyBody: 'Click the smiley to share feedback with your team, directly on smileyface.dev.',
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

/** German, smileyface's informal du. */
export const germanTexts: SmileyfaceFeedbackTexts = {
	title: 'Feedback',
	cancel: 'Abbrechen',
	send: 'Senden',
	sending: 'Wird gesendet…',
	message: 'Was soll anders sein?',
	hint: 'Zeichne auf den Screenshot',
	undo: 'Rückgängig',
	dictate: 'Diktieren',
	stopDictating: 'Diktat beenden',
	listening: 'Hört zu…',
	speechUnavailable: 'Spracherkennung ist nicht verfügbar.',
	failed: 'Es konnte nicht gesendet werden. Versuch es noch mal.',
	open: 'Feedback senden',
	close: 'Schließen',
	reset: 'Zurück in die Ecke',
	smileyTitle: 'Feedback mit einem Klick',
	smileyBody: 'Klick auf den Smiley und teile Feedback mit deinem Team, direkt auf smileyface.dev.',
	dontShowAgain: 'Nicht mehr anzeigen',
	gotIt: 'Verstanden',
	anonymous: 'Anonym',
	signIn: 'Anmelden',
	signOut: 'Abmelden',
	signInTitle: 'Mit deinem smileyface-Konto anmelden',
	email: 'E-Mail',
	sendCode: 'Code senden',
	codeSent: 'Gib den Code ein, den wir dir gemailt haben.',
	code: 'Code',
	noAccount: 'Zu dieser E-Mail gibt es kein smileyface-Konto.',
	wrongCode: 'Der Code ist falsch oder abgelaufen.',
	notMember: 'Dieses Konto gehört nicht zu diesem Projekt. Bitte das Team, dich hinzuzufügen.',
	tooMany: 'Zu viele Versuche. Warte ein paar Minuten und versuch es dann noch einmal.',
	signInFailed: 'Die Anmeldung hat nicht geklappt. Versuch es noch einmal.'
};

/** Turkish, smileyface's informal sen. */
export const turkishTexts: SmileyfaceFeedbackTexts = {
	title: 'Geri bildirim',
	cancel: 'İptal',
	send: 'Gönder',
	sending: 'Gönderiliyor…',
	message: 'Ne farklı olmalı?',
	hint: 'Ekran görüntüsünün üzerine çiz',
	undo: 'Geri al',
	dictate: 'Dikte et',
	stopDictating: 'Dikteyi durdur',
	listening: 'Dinleniyor…',
	speechUnavailable: 'Konuşma tanıma kullanılamıyor.',
	failed: 'Gönderilemedi. Tekrar dene.',
	open: 'Geri bildirim gönder',
	close: 'Kapat',
	reset: 'Köşeye geri',
	smileyTitle: 'Tek tıkla geri bildirim',
	smileyBody: "Gülen yüze tıkla, geri bildirimini doğrudan smileyface.dev'de ekibinle paylaş.",
	dontShowAgain: 'Bir daha gösterme',
	gotIt: 'Anladım',
	anonymous: 'Anonim',
	signIn: 'Giriş yap',
	signOut: 'Çıkış yap',
	signInTitle: 'smileyface hesabınla giriş yap',
	email: 'E-posta',
	sendCode: 'Kod gönder',
	codeSent: 'Sana e-postayla gönderdiğimiz kodu gir.',
	code: 'Kod',
	noAccount: 'Bu e-postayla bir smileyface hesabı yok.',
	wrongCode: 'Kod yanlış ya da süresi dolmuş.',
	notMember: 'Bu hesap bu projeye dahil değil. Ekibe seni eklemesini söyle.',
	tooMany: 'Çok fazla deneme. Birkaç dakika bekle, sonra tekrar dene.',
	signInFailed: 'Giriş yapılamadı. Tekrar dene.'
};

/** The texts built in for a language, e.g. `de-AT` or `tr`: by its first subtag, English for any other. */
export function textsForLanguage(language: string): SmileyfaceFeedbackTexts {
	switch (language.split(/[-_]/)[0]!.toLowerCase()) {
		case 'de':
			return germanTexts;
		case 'tr':
			return turkishTexts;
		default:
			return englishTexts;
	}
}
