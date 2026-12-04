import { createContext, destroyContext, domToForeignObjectSvg } from 'modern-screenshot';

/** What a screenshot may come as from a capture of the app's own, e.g. a PNG of Electron's capturePage. */
export type Screenshot = Blob | ImageBitmap | HTMLCanvasElement | HTMLImageElement;

/** [screenshot] as a bitmap to draw. */
export async function toBitmap(screenshot: Screenshot): Promise<ImageBitmap> {
	return screenshot instanceof ImageBitmap ? screenshot : createImageBitmap(screenshot);
}

/**
 * The part of the page in the window, without [exclude] and what the page shows without JavaScript, at the pixel
 * ratio of the screen, at most 2. A page can't take a screenshot of itself without asking the tester, so the page is
 * drawn from its DOM: a clone of <body>, its scrolled boxes as they are scrolled and what sticks where it sticks, in a
 * picture of the window's size. Never a picture of the whole page, which on a long one is more than a browser draws:
 * Safari on an iPhone draws no canvas over 16.7 million pixels and runs out of memory before, Chrome and Safari on a
 * Mac none over 268 million.
 */
export async function captureWindow(exclude: Node): Promise<ImageBitmap> {
	const scale = Math.min(window.devicePixelRatio || 1, 2);
	const width = window.innerWidth;
	const height = window.innerHeight;
	const background = backgroundOf(document.documentElement);
	const body = document.body.getBoundingClientRect();
	const { scrollX, scrollY } = window;
	const { scrollWidth, scrollHeight } = document.documentElement;
	const stuck = markStuck();
	const context = await createContext(document.body, {
		scale,
		backgroundColor: background,
		// <body> where it is in the document, the margin of the browser's stylesheet in it.
		style: { margin: `${body.top + scrollY}px 0 0 ${body.left + scrollX}px` },
		// <noscript> too: with JavaScript on, the page never shows it, the clone would.
		filter: (node) => node !== exclude && node.nodeName !== 'NOSCRIPT',
		features: { restoreScrollPosition: true },
		// What sticks to the window or a box as it scrolls is drawn where it sticks.
		onCloneNode: (clone) => {
			if (!(clone instanceof HTMLElement)) return;
			for (const element of clone.querySelectorAll<HTMLElement>(`[${stuckAttribute}]`)) {
				const [x = 0, y = 0] = (element.getAttribute(stuckAttribute) ?? '').split(' ').map(Number);
				element.removeAttribute(stuckAttribute);
				element.style.position = 'relative';
				// Its offsets only these, not the logical ones of the styles Safari copies, which would win over them.
				for (const side of logicalInsets) element.style.removeProperty(side);
				element.style.inset = `${y}px auto auto ${x}px`;
			}
		}
	}).catch((error: unknown) => {
		unmark(stuck);
		throw error;
	});
	try {
		const svg = await domToForeignObjectSvg(context).finally(() => unmark(stuck));
		const page = svg.querySelector('foreignObject');
		const clone = page?.firstElementChild;
		if (!page || !clone) throw new Error('The page could not be cloned.');
		// The clone in the document, scrolled as the page is: what is placed in the document is where it is in it,
		// what is fixed to the window where it is in the window. The document moved, not the picture's view of it,
		// which Safari draws without what is positioned.
		const documentBox = document.createElement('div');
		documentBox.style.cssText =
			'display: flow-root; position: relative; ' +
			`width: ${scrollWidth}px; height: ${scrollHeight}px; margin: ${-scrollY}px 0 0 ${-scrollX}px`;
		documentBox.append(clone);
		page.append(documentBox);
		svg.setAttribute('width', `${width}`);
		svg.setAttribute('height', `${height}`);
		svg.setAttribute('viewBox', `0 0 ${width} ${height}`);
		const picture = await loadPicture(svg);
		const visible = document.createElement('canvas');
		visible.width = Math.round(width * scale);
		visible.height = Math.round(height * scale);
		const canvas = visible.getContext('2d');
		if (!canvas) throw new Error('There is no 2D canvas.');
		const draw = () => {
			canvas.fillStyle = background;
			canvas.fillRect(0, 0, visible.width, visible.height);
			canvas.drawImage(picture, 0, 0, visible.width, visible.height);
		};
		draw();
		// Safari and Firefox decode the images in the picture only once it is drawn, the first time without them:
		// drawn again until they are there, a few times at most, however many images the page has.
		for (let i = 0; i < Math.min(context.drawImageCount, redraws); i++) {
			await new Promise((resolve) => setTimeout(resolve, redrawDelay));
			draw();
		}
		return await createImageBitmap(visible);
	} finally {
		destroyContext(context);
	}
}

/** How often Safari and Firefox draw the picture again, and how long they wait before each time, in milliseconds. */
const redraws = 3;
const redrawDelay = 100;

/** [svg] as an image to draw. */
async function loadPicture(svg: SVGElement): Promise<HTMLImageElement> {
	// What XML can't have, which some pages' text does.
	const xml = new XMLSerializer()
		.serializeToString(svg)
		// eslint-disable-next-line no-control-regex
		.replace(/[\u0000-\u0008\v\f\u000E-\u001F\uD800-\uDFFF\uFFFE\uFFFF]/gu, '');
	const image = new Image();
	image.decoding = 'sync';
	await new Promise<void>((resolve, reject) => {
		image.onload = () => resolve();
		image.onerror = () => reject(new Error('The screenshot could not be drawn.'));
		image.src = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(xml)}`;
	});
	return image;
}

/** The attribute that says how far an element that sticks is from where it would be without, while it is cloned. */
const stuckAttribute = 'data-smileyface-feedback-stuck';

/**
 * Marks the elements of the page that stick to the window or a box as it scrolls, which the clone draws where they
 * would be without: how far they are from there, measured with all of them put back at once, and returns them.
 */
function markStuck(): HTMLElement[] {
	const sticky = [...document.body.querySelectorAll('*')].filter(
		(element): element is HTMLElement =>
			element instanceof HTMLElement && getComputedStyle(element).position === 'sticky'
	);
	if (sticky.length === 0) return [];
	const there = sticky.map((element) => element.getBoundingClientRect());
	const styles = sticky.map((element) => element.getAttribute('style'));
	for (const element of sticky) element.style.setProperty('position', 'static', 'important');
	const without = sticky.map((element) => element.getBoundingClientRect());
	sticky.forEach((element, i) => {
		const style = styles[i];
		if (style === null || style === undefined) element.removeAttribute('style');
		else element.setAttribute('style', style);
	});
	return sticky.filter((element, i) => {
		const x = there[i]!.left - without[i]!.left;
		const y = there[i]!.top - without[i]!.top;
		if (x === 0 && y === 0) return false;
		element.setAttribute(stuckAttribute, `${x} ${y}`);
		return true;
	});
}

/** The properties that say where a positioned element is by the direction of its text. */
const logicalInsets = [
	'inset-block',
	'inset-block-start',
	'inset-block-end',
	'inset-inline',
	'inset-inline-start',
	'inset-inline-end'
];

/** Takes the marks of [markStuck] off the page again. */
function unmark(stuck: HTMLElement[]): void {
	for (const element of stuck) element.removeAttribute(stuckAttribute);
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
