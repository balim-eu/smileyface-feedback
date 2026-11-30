/** What a screenshot may come as from a capture of the app's own, e.g. a PNG of Electron's capturePage. */
export type Screenshot = Blob | ImageBitmap | HTMLCanvasElement | HTMLImageElement;
/** [screenshot] as a bitmap to draw. */
export declare function toBitmap(screenshot: Screenshot): Promise<ImageBitmap>;
/**
 * The part of the page in the window, without [exclude] and what the page shows without JavaScript, at the pixel
 * ratio of the screen, at most 2. A page can't
 * take a screenshot of itself without asking the tester, so the page is drawn from its DOM: <body> from its top,
 * its scrolled boxes as they are scrolled, then cut to the window.
 */
export declare function captureWindow(exclude: Node): Promise<ImageBitmap>;
