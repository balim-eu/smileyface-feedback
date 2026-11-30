import type { SmileyfaceFeedbackTexts } from './texts';
/**
 * The smiley, always over the app: it pulses and twinkles, the tester drags it anywhere in the window, and a click,
 * Enter or Space opens the feedback.
 */
export declare class Smiley {
    private readonly onOpen;
    private readonly element;
    private readonly button;
    private readonly canvas;
    private readonly label;
    private readonly motion;
    private readonly start;
    /** Where the smiley is, from 0 to 1 of the room it has: the bottom right at first. */
    private at;
    private hovered;
    private focused;
    private dragging;
    /** Where the pointer pressed the smiley, from its top left, until it is let go. */
    private grab;
    /** Whether the press that ends now dragged, so its click opens nothing. */
    private dragged;
    private frame;
    constructor(root: ShadowRoot, texts: SmileyfaceFeedbackTexts, onOpen: () => void);
    setTexts(texts: SmileyfaceFeedbackTexts): void;
    show(): void;
    /** Takes the smiley out of the window, e.g. while the feedback is open. */
    hide(): void;
    focus(): void;
    destroy(): void;
    /** The room the smiley moves in, the window without the margins and the smiley itself. */
    private room;
    /** Puts the smiley where it is in the window, and its label beside it, toward the middle. */
    private readonly place;
    /** The scale and the label of the pointer on it, the keyboard's focus or a drag. */
    private restyle;
    private readonly onClick;
    private readonly onPointerDown;
    private readonly onPointerMove;
    private readonly onPointerEnd;
    private readonly onPointerEnter;
    private readonly onPointerLeave;
    private readonly onFocusChange;
    /** Draws the smiley at the phase of its round, every frame unless the system reduces motion. */
    private readonly animate;
    private paint;
}
