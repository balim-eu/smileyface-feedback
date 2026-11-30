/** The inks to draw on the screenshot with, the first by default. */
export declare const inks: readonly ["#EF4444", "#FFC93C", "#3B82F6", "#FFFFFF", "#141414"];
/** A line on the screenshot, each point from 0 to 1 of its width and height. */
export interface Stroke {
    color: string;
    points: [number, number][];
}
/** The lines drawn on the screenshot. */
export declare class Drawing {
    readonly strokes: Stroke[];
    get isEmpty(): boolean;
    start(x: number, y: number, color: string): void;
    extend(x: number, y: number): void;
    undo(): void;
}
/**
 * Draws [strokes] over [width] × [height] pixels of [context]: round lines as wide as 1.6 % of the shorter side,
 * smoothed through the middles of their points, a dot for a single point.
 */
export declare function paintStrokes(context: CanvasRenderingContext2D, strokes: readonly Stroke[], width: number, height: number): void;
/** [screenshot] with [strokes] on it, as a PNG in its resolution. */
export declare function renderPng(screenshot: ImageBitmap, strokes: readonly Stroke[]): Promise<Blob>;
