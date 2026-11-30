import { domToCanvas } from 'modern-screenshot';

/** What a screenshot may come as from a capture of the app's own, e.g. a PNG of Electron's capturePage. */
export type Screenshot = Blob | ImageBitmap | HTMLCanvasElement | HTMLImageElement;

/** [screenshot] as a bitmap to draw. */
export async function toBitmap(screenshot: Screenshot): Promise<ImageBitmap> {
	return screenshot instanceof ImageBitmap ? screenshot : createImageBitmap(screenshot);
}

/**
 * The part of the page in the window, without [exclude] and what the page shows without JavaScript, at the pixel
 * ratio of the screen, at most 2. A page can't
 * take a screenshot of itself without asking the tester, so the page is drawn from its DOM: <body> from its top,
 * its scrolled boxes as they are scrolled, then cut to the window.
 */
export async function captureWindow(exclude: Node): Promise<ImageBitmap> {
	const scale = Math.min(window.devicePixelRatio || 1, 2);
	const background = backgroundOf(document.documentElement);
	const body = document.body.getBoundingClientRect();
	const page = await domToCanvas(document.body, {
		scale,
		backgroundColor: background,
		// <body> without the margin it has around it, which the clone would have from the browser's stylesheet.
		style: { margin: '0' },
		// <noscript> too: with JavaScript on, the page never shows it, the clone would.
		filter: (node) => node !== exclude && node.nodeName !== 'NOSCRIPT',
		features: { restoreScrollPosition: true },
		// What is fixed to the window is drawn where it is in the window, wherever the page is scrolled to.
		onCloneNode: (clone) => {
			if (!(clone instanceof HTMLElement) || (body.left === 0 && body.top === 0)) return;
			for (const element of fixedToWindow(clone)) {
				element.style.translate = `${-body.left}px ${-body.top}px`;
			}
		}
	});
	const visible = document.createElement('canvas');
	visible.width = Math.round(window.innerWidth * scale);
	visible.height = Math.round(window.innerHeight * scale);
	const context = visible.getContext('2d');
	if (!context) throw new Error('There is no 2D canvas.');
	context.fillStyle = background;
	context.fillRect(0, 0, visible.width, visible.height);
	context.drawImage(page, Math.round(body.left * scale), Math.round(body.top * scale));
	return createImageBitmap(visible);
}

/** The color the page stands on: the one of <html>, else of <body>, else the one of its color scheme. */
function backgroundOf(root: HTMLElement): string {
	for (const element of [root, document.body]) {
		const color = getComputedStyle(element).backgroundColor;
		if (color && color !== 'transparent' && color !== 'rgba(0, 0, 0, 0)') return color;
	}
	return getComputedStyle(root).colorScheme.includes('dark') &&
		window.matchMedia('(prefers-color-scheme: dark)').matches
		? '#121212'
		: '#ffffff';
}

/** What decides where a fixed box is, when an ancestor has it: the box of the ancestor instead of the window. */
const containing = [
	'transform',
	'translate',
	'rotate',
	'scale',
	'filter',
	'perspective',
	'backdrop-filter'
];

/** The elements in [element] fixed to the window: the styles of the page are on each element of the clone. */
function* fixedToWindow(element: HTMLElement): Generator<HTMLElement> {
	for (const child of element.children) {
		if (!(child instanceof HTMLElement)) continue;
		if (child.style.position === 'fixed') yield child;
		const contains =
			containing.some((name) => !['', 'none'].includes(child.style.getPropertyValue(name))) ||
			/paint|layout|strict|content/.test(child.style.contain);
		if (!contains) yield* fixedToWindow(child);
	}
}
