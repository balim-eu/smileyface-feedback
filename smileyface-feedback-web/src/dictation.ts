// The Web Speech API's recognition, which TypeScript's DOM types leave out: what the dictation uses of it.
interface Recognition extends EventTarget {
	continuous: boolean;
	interimResults: boolean;
	lang: string;
	onstart: (() => void) | null;
	onresult: ((event: { results: ArrayLike<ArrayLike<{ transcript: string }>> }) => void) | null;
	onerror: ((event: { error: string }) => void) | null;
	onend: (() => void) | null;
	start(): void;
	stop(): void;
	abort(): void;
}

type RecognitionConstructor = new () => Recognition;

/** The errors after which the browser won't recognize speech, as opposed to having heard nothing. */
const refusals = new Set([
	'not-allowed',
	'service-not-allowed',
	'audio-capture',
	'network',
	'language-not-supported'
]);

/** Turns what the tester says into text at the end of the message, with the speech recognition of the browser. */
export class Dictation {
	listening = false;

	/** Whether the browser has no speech recognition, or refused it, found on a start. */
	unavailable = false;

	private recognition: Recognition | null = null;

	constructor(private readonly onChange: () => void) {}

	/**
	 * Listens until [stop], giving [onText] the message: [message] with what was said after it, in the language
	 * [lang].
	 */
	start(message: string, lang: string, onText: (text: string) => void): void {
		if (this.recognition) return;
		const scope = globalThis as {
			SpeechRecognition?: RecognitionConstructor;
			webkitSpeechRecognition?: RecognitionConstructor;
		};
		const Speech = scope.SpeechRecognition ?? scope.webkitSpeechRecognition;
		if (!Speech) {
			this.set({ unavailable: true });
			return;
		}
		const before = message.trimEnd();
		const recognition = new Speech();
		this.recognition = recognition;
		recognition.continuous = true;
		recognition.interimResults = true;
		recognition.lang = lang;
		recognition.onstart = () => this.set({ listening: true, unavailable: false });
		recognition.onresult = ({ results }) => {
			const said = Array.from(results, (result) => result[0]?.transcript.trim() ?? '')
				.filter(Boolean)
				.join(' ');
			onText([before, said].filter(Boolean).join(' '));
		};
		recognition.onerror = ({ error }) => {
			if (refusals.has(error)) this.unavailable = true;
		};
		recognition.onend = () => {
			if (this.recognition === recognition) this.recognition = null;
			this.set({ listening: false });
		};
		try {
			recognition.start();
		} catch {
			this.recognition = null;
			this.set({ listening: false, unavailable: true });
		}
	}

	/** Stops listening; what was said last still comes. */
	stop(): void {
		this.recognition?.stop();
	}

	/** Stops listening at once, without telling anyone. */
	dispose(): void {
		const recognition = this.recognition;
		this.recognition = null;
		if (!recognition) return;
		recognition.onresult = recognition.onend = recognition.onerror = recognition.onstart = null;
		recognition.abort();
	}

	private set(state: { listening?: boolean; unavailable?: boolean }): void {
		this.listening = state.listening ?? this.listening;
		this.unavailable = state.unavailable ?? this.unavailable;
		this.onChange();
	}
}
