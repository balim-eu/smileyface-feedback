import type { SmileyfaceFeedbackTexts } from './texts';
/**
 * The intro as the page opens, a dialog in the middle of the window over the dimmed page: what the smiley does, a
 * checkbox that keeps the intro away from then on, and Got it. Got it, Escape, a click beside it and the feedback
 * opening take it away.
 */
export declare class Intro {
    /** The intro went; whether the tester ticked "Don't show again". */
    private readonly onClosed;
    private readonly layer;
    private readonly card;
    private readonly title;
    private readonly body;
    private readonly checkbox;
    private readonly checkLabel;
    private readonly gotIt;
    private closed;
    constructor(root: ShadowRoot, texts: SmileyfaceFeedbackTexts, 
    /** The intro went; whether the tester ticked "Don't show again". */
    onClosed: (dontShowAgain: boolean) => void);
    setTexts(texts: SmileyfaceFeedbackTexts): void;
    /** Takes the intro away and says whether the tester ticked "Don't show again". */
    close(): void;
}
