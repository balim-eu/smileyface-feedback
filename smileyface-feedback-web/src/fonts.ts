import bricolage from '../fonts/BricolageGrotesque-Bold.woff2?inline';
import figtree from '../fonts/Figtree.woff2?inline';

/** Bricolage Grotesque, the headings of smileyface.dev, under a name of the feedback's own. */
export const headingFont = 'Smileyface Feedback Bricolage Grotesque';

/** Figtree, the text of smileyface.dev, under a name of the feedback's own. */
export const textFont = 'Smileyface Feedback Figtree';

let loaded: Promise<unknown> | null = null;

/**
 * Adds the fonts to the page, once: from their bytes, which the package brings, rather than from a URL, so neither
 * the app's bundler nor its Content Security Policy has a say.
 */
export function loadFonts(): Promise<unknown> {
	loaded ??= Promise.all(
		[
			new FontFace(headingFont, bytes(bricolage), { weight: '700' }),
			new FontFace(textFont, bytes(figtree), { weight: '300 900' })
		].map((face) => {
			document.fonts.add(face);
			return face.load();
		})
	).catch(() => undefined);
	return loaded;
}

/** The bytes of a data URL of base64. */
function bytes(dataUrl: string): Uint8Array<ArrayBuffer> {
	const binary = atob(dataUrl.slice(dataUrl.indexOf(',') + 1));
	return Uint8Array.from(binary, (character) => character.charCodeAt(0));
}
