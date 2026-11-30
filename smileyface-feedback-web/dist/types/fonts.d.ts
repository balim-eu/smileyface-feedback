/** Bricolage Grotesque, the headings of smileyface.dev, under a name of the feedback's own. */
export declare const headingFont = "Smileyface Feedback Bricolage Grotesque";
/** Figtree, the text of smileyface.dev, under a name of the feedback's own. */
export declare const textFont = "Smileyface Feedback Figtree";
/**
 * Adds the fonts to the page, once: from their bytes, which the package brings, rather than from a URL, so neither
 * the app's bundler nor its Content Security Policy has a say.
 */
export declare function loadFonts(): Promise<unknown>;
