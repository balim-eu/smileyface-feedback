import type { SmileyfaceFeedbackTexts } from './texts';
export interface Rect {
    left: number;
    top: number;
    width: number;
    height: number;
}
export interface DialogOptions {
    root: ShadowRoot;
    screenshot: ImageBitmap;
    /** Where the app is in the window, which the screenshot zooms from and back into. */
    origin: () => Rect;
    texts: SmileyfaceFeedbackTexts;
    /** Who sends it, above the message: the account signed in, else Anonymous. */
    account: HTMLElement;
    /** The language to dictate in, e.g. en-US. */
    lang: string;
    /** Sends the message and the screenshot with its lines as a PNG; whether it was sent. */
    send(message: string, png: Blob): Promise<boolean>;
    /** The dialog is gone, sent or not. */
    onClosed(): void;
}
/**
 * The feedback, a dialog in the middle of the window: the screenshot zooms from the window into it to be drawn on,
 * beside or under the message, with Cancel and Send at the bottom. Escape and a click beside it close it, Cmd or
 * Ctrl with Enter sends.
 */
export declare class FeedbackDialog {
    private readonly options;
    private readonly dialog;
    private readonly barrier;
    private readonly card;
    private readonly back;
    private readonly header;
    private readonly closeButton;
    private readonly body;
    private readonly frame;
    private readonly shot;
    private readonly overlay;
    private readonly ink;
    private readonly hint;
    private readonly edge;
    private readonly tools;
    private readonly inkButtons;
    private readonly undoButton;
    private readonly composer;
    private readonly field;
    private readonly note;
    private readonly textarea;
    private readonly mic;
    private readonly footer;
    private readonly cancelButton;
    private readonly sendButton;
    private readonly sendLabel;
    private readonly mac;
    private readonly drawing;
    private readonly dictation;
    private color;
    private sending;
    private failed;
    private closing;
    private disposed;
    private animations;
    constructor(options: DialogOptions);
    /** Sizes the screenshot again, e.g. once what is above the message changed. */
    relayout(): void;
    /** Takes the dialog away at once, without a word. */
    dispose(): void;
    private get canSend();
    /** Closes the dialog without sending, unless it is sending. */
    private readonly dismiss;
    /** Zooms the screenshot back out into the app, and the dialog goes. */
    private close;
    private send;
    private readonly dictate;
    private readonly onKeyDown;
    /** The point of [event] on the screenshot, from 0 to 1 of its width and height. */
    private pointOf;
    private readonly onInkDown;
    private readonly onInkMove;
    /** Shows the state: what can be pressed, the ink, the note under the message, the label of Send. */
    private render;
    /**
     * Sizes the screenshot to the room the dialog has in the window: beside the message from a content width of 760,
     * the message as high as the screenshot, else above it; as big as fits without changing its proportions.
     */
    private readonly layout;
    /** Lets the message fill the field, scrolling when it is longer. */
    private fill;
    /** Makes the message as high as its text, from [min] to [max] lines, scrolling beyond. */
    private grow;
    /** Draws the lines on the screenshot at the resolution of the screen. */
    private paintInk;
    /**
     * Brings the dialog in, or takes it out: the screenshot zooms from where the app is in the window into its frame,
     * or back, while the barrier, the card and what is on it fade in and rise, or fade out and sink.
     */
    private transition;
}
