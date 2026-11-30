/** Turns what the tester says into text at the end of the message, with the speech recognition of the browser. */
export declare class Dictation {
    private readonly onChange;
    listening: boolean;
    /** Whether the browser has no speech recognition, or refused it, found on a start. */
    unavailable: boolean;
    private recognition;
    constructor(onChange: () => void);
    /**
     * Listens until [stop], giving [onText] the message: [message] with what was said after it, in the language
     * [lang].
     */
    start(message: string, lang: string, onText: (text: string) => void): void;
    /** Stops listening; what was said last still comes. */
    stop(): void;
    /** Stops listening at once, without telling anyone. */
    dispose(): void;
    private set;
}
