import { afterEach, beforeEach, describe, expect, test, vi } from 'vitest';
import { page, userEvent } from 'vitest/browser';

import {
	attachFeedback,
	englishTexts,
	germanTexts,
	textsForLanguage,
	turkishTexts,
	type SmileyfaceFeedback,
	type SmileyfaceFeedbackOptions
} from '../src';
import { reportFields, sendFeedback } from '../src/report';

const url = 'https://feedback.example.com/shop?token=secret';

let feedback: SmileyfaceFeedback | null = null;

/** The feedback on the page, without its intro unless [options] want it. */
function attach(options: Partial<SmileyfaceFeedbackOptions> = {}): SmileyfaceFeedback {
	feedback = attachFeedback({ url, intro: false, ...options });
	return feedback;
}

/** The page anew, e.g. the next page of a site: the feedback attached again. */
function reattach(options: Partial<SmileyfaceFeedbackOptions> = {}): SmileyfaceFeedback {
	feedback?.detach();
	return attach(options);
}

/** The shadow root of the feedback. */
function root(): ShadowRoot {
	const host = document.querySelector('smileyface-feedback');
	if (!host?.shadowRoot) throw new Error('The feedback is not attached.');
	return host.shadowRoot;
}

function find<T extends Element = HTMLElement>(selector: string): T {
	const element = root().querySelector<T>(selector);
	if (!element) throw new Error(`There is no ${selector}.`);
	return element;
}

const smiley = () => find<HTMLButtonElement>('.face');
const dialog = () => root().querySelector<HTMLDialogElement>('dialog');
const textarea = () => find<HTMLTextAreaElement>('textarea');
const sendButton = () => find<HTMLButtonElement>('.send');

/** The button that puts the smiley back, a badge at its bottom right: its center 22 right of and below the smiley's. */
function expectResetAtBottomRight(): void {
	const face = smiley().getBoundingClientRect();
	const reset = find('.reset').getBoundingClientRect();
	expect(reset.width).toBe(24);
	expect(reset.left + reset.width / 2 - (face.left + face.width / 2)).toBeCloseTo(22, 0);
	expect(reset.top + reset.height / 2 - (face.top + face.height / 2)).toBeCloseTo(22, 0);
}

async function open(): Promise<void> {
	await userEvent.click(page.elementLocator(smiley()));
	await expect.poll(() => dialog()?.open ?? false, { timeout: 5000 }).toBe(true);
	// Until the screenshot has zoomed in.
	await expect.poll(() => dialog()?.getAnimations({ subtree: true }).every(finished)).toBe(true);
}

const finished = (animation: Animation) => animation.playState === 'finished';

/** Draws a line on the screenshot from 30 % to 60 % of its width, at 40 % of its height. */
async function draw(): Promise<void> {
	const ink = page.elementLocator(find('.ink'));
	const box = find('.ink').getBoundingClientRect();
	await userEvent.dragAndDrop(ink, ink, {
		sourcePosition: { x: box.width * 0.3, y: box.height * 0.4 },
		targetPosition: { x: box.width * 0.6, y: box.height * 0.4 }
	});
}

/** The color of the pixel at [x], [y] of [canvas], e.g. [255, 0, 0]. */
function pixel(canvas: HTMLCanvasElement, x: number, y: number): number[] {
	const [r, g, b] = canvas.getContext('2d')!.getImageData(x, y, 1, 1).data;
	return [r!, g!, b!];
}

beforeEach(async () => {
	localStorage.clear();
	sessionStorage.clear();
	await page.viewport(1280, 800);
	document.documentElement.lang = 'en-GB';
	document.body.style.margin = '0';
	document.body.innerHTML =
		'<div style="height: 400px; background: rgb(0, 0, 255)"></div>' +
		'<div style="height: 2000px; background: rgb(0, 128, 0)"></div>';
	window.scrollTo(0, 0);
});

afterEach(() => {
	feedback?.detach();
	feedback = null;
	vi.restoreAllMocks();
	vi.unstubAllGlobals();
});

describe('the smiley', () => {
	test('is at the bottom right of the window', () => {
		attach();
		const box = smiley().getBoundingClientRect();
		expect([box.right, box.bottom]).toEqual([1280 - 20, 800 - 20]);
		expect(smiley().getAttribute('aria-label')).toBe('Send feedback');
	});

	test('names itself beside it, toward the middle, while the pointer is on it', async () => {
		attach();
		await userEvent.hover(page.elementLocator(smiley()));
		const label = find('.label');
		await expect.poll(() => getComputedStyle(label).opacity).toBe('1');
		expect(label.textContent).toBe('Feedback');
		expect(label.getBoundingClientRect().right).toBeLessThan(smiley().getBoundingClientRect().left);
	});

	test('goes where the tester drags it, and stays there when the window changes', async () => {
		attach();
		const target = document.createElement('div');
		target.style.cssText = 'position: fixed; left: 200px; top: 150px; width: 10px; height: 10px';
		document.body.append(target);
		await userEvent.dragAndDrop(page.elementLocator(smiley()), page.elementLocator(target));
		const box = smiley().getBoundingClientRect();
		expect(box.left + box.width / 2).toBeCloseTo(205, 0);
		expect(box.top + box.height / 2).toBeCloseTo(155, 0);
		expect(dialog()).toBeNull();
		await page.viewport(640, 800);
		expect(smiley().getBoundingClientRect().left).toBeLessThan(205 - 24);
	});

	test('stays where the tester put it on the next page, and goes back into its corner', async () => {
		attach();
		expect(find('.reset').hidden).toBe(true);
		const target = document.createElement('div');
		target.style.cssText = 'position: fixed; left: 300px; top: 200px; width: 10px; height: 10px';
		document.body.append(target);
		await userEvent.dragAndDrop(page.elementLocator(smiley()), page.elementLocator(target));
		expect(find('.reset').hidden).toBe(false);
		expect(find('.reset').getAttribute('aria-label')).toBe('Back to the corner');
		expectResetAtBottomRight();

		reattach();
		const box = smiley().getBoundingClientRect();
		expect(box.left + box.width / 2).toBeCloseTo(305, 0);
		await userEvent.click(page.elementLocator(find('.reset')));
		await expect
			.poll(() => {
				const corner = smiley().getBoundingClientRect();
				return [corner.right, corner.bottom];
			})
			.toEqual([1260, 780]);
		expect(find('.reset').hidden).toBe(true);

		reattach();
		expect(smiley().getBoundingClientRect().right).toBe(1260);
	});

	test('keeps the button that puts it back at its bottom right, on either side of the window', async () => {
		attach();
		const target = document.createElement('div');
		document.body.append(target);
		for (const left of [300, 1000]) {
			target.style.cssText = `position: fixed; left: ${left}px; top: 200px; width: 10px; height: 10px`;
			await userEvent.dragAndDrop(page.elementLocator(smiley()), page.elementLocator(target));
			expectResetAtBottomRight();
		}
	});

	test('opens the feedback with Enter', async () => {
		attach();
		smiley().focus();
		await userEvent.keyboard('{Enter}');
		await expect.poll(() => dialog()?.open ?? false, { timeout: 5000 }).toBe(true);
	});
});

describe('the intro', () => {
	const intro = () => root().querySelector<HTMLElement>('.intro');

	test('shows in the middle of the window as the page opens, once a session', async () => {
		attach({ intro: true });
		expect(intro()?.querySelector('.intro-title')?.textContent).toBe('Feedback, one click away');
		expect(intro()?.getAttribute('aria-modal')).toBe('true');
		expect(find('.got-it').textContent).toBe('Got it');
		expect(find('.check').textContent).toBe("Don't show again");
		expect(root().activeElement).toBe(find('.got-it'));
		await expect
			.poll(() => {
				const card = intro()!.getBoundingClientRect();
				return [Math.round(card.left + card.width / 2), Math.round(card.top + card.height / 2)];
			})
			.toEqual([640, 400]);

		await userEvent.click(page.elementLocator(find('.got-it')));
		expect(intro()).toBeNull();
		reattach({ intro: true });
		expect(intro(), 'the same session').toBeNull();
		sessionStorage.clear();
		reattach({ intro: true });
		expect(intro(), 'a new session').not.toBeNull();
	});

	test("never shows again once the tester ticks Don't show again", async () => {
		attach({ intro: true });
		await userEvent.click(page.elementLocator(find('.check input')));
		await userEvent.click(page.elementLocator(find('.got-it')));
		sessionStorage.clear();
		reattach({ intro: true });
		expect(intro()).toBeNull();
	});

	test('goes with Escape and a click beside it, and when the feedback opens', async () => {
		attach({ intro: true });
		await userEvent.keyboard('{Escape}');
		expect(intro()).toBeNull();

		sessionStorage.clear();
		reattach({ intro: true });
		await userEvent.click(page.elementLocator(find('.intro-layer')), {
			position: { x: 10, y: 10 }
		});
		expect(intro()).toBeNull();

		sessionStorage.clear();
		reattach({ intro: true });
		await feedback!.open();
		expect(intro()).toBeNull();
		await expect.poll(() => dialog()?.open ?? false).toBe(true);
	});
});

describe('the dialog', () => {
	test('shows a screenshot of the window, without the smiley, where the page is scrolled to', async () => {
		window.scrollTo(0, 300);
		attach();
		await open();
		const shot = find<HTMLCanvasElement>('.shot');
		const scale = Math.min(window.devicePixelRatio, 2);
		expect([shot.width, shot.height]).toEqual([1280 * scale, 800 * scale]);
		// The blue box ends 100 pixels down the window, the green one fills the rest.
		expect(pixel(shot, 0, 0)).toEqual([0, 0, 255]);
		expect(pixel(shot, 10, 50 * scale)).toEqual([0, 0, 255]);
		expect(pixel(shot, 10, 300 * scale)).toEqual([0, 128, 0]);
		expect(pixel(shot, shot.width - 44 * scale, shot.height - 44 * scale)).toEqual([0, 128, 0]);
		expect(smiley().closest('.smiley')?.hasAttribute('hidden')).toBe(true);
	});

	test('leaves out what the page shows without JavaScript', async () => {
		document.body.insertAdjacentHTML(
			'afterbegin',
			'<noscript>This page needs JavaScript.</noscript>'
		);
		attach();
		await open();
		const shot = find<HTMLCanvasElement>('.shot');
		// The blue box at the top of the window, as the page shows it, no line of text above it.
		expect(pixel(shot, 0, 0)).toEqual([0, 0, 255]);
		expect(pixel(shot, 40, 8)).toEqual([0, 0, 255]);
	});

	test('shows what is fixed to the window, and boxes as they are scrolled', async () => {
		document.body.insertAdjacentHTML(
			'beforeend',
			'<header style="position: fixed; top: 0; left: 0; right: 0; height: 40px; background: rgb(255, 0, 0)"></header>' +
				'<div id="pane" style="position: fixed; top: 100px; left: 0; width: 200px; height: 200px; overflow-y: auto">' +
				'<div style="height: 300px; background: rgb(255, 255, 0)"></div>' +
				'<div style="height: 300px; background: rgb(0, 255, 255)"></div></div>'
		);
		window.scrollTo(0, 500);
		document.getElementById('pane')!.scrollTop = 250;
		attach();
		await open();
		const shot = find<HTMLCanvasElement>('.shot');
		const scale = Math.min(window.devicePixelRatio, 2);
		expect(pixel(shot, 10, 20 * scale)).toEqual([255, 0, 0]);
		expect(pixel(shot, 10, 120 * scale)).toEqual([255, 255, 0]);
		expect(pixel(shot, 10, 200 * scale)).toEqual([0, 255, 255]);
		expect(pixel(shot, 400 * scale, 200 * scale)).toEqual([0, 128, 0]);
	});

	test('shows what is positioned and moved where it is, on a scrolled page with a margin', async () => {
		document.body.style.margin = '8px';
		document.body.innerHTML =
			'<div style="height: 400px; background: rgb(0, 0, 255)"></div>' +
			'<div style="position: relative; height: 2000px; background: rgb(0, 128, 0)">' +
			'<div style="position: absolute; top: 300px; left: 0; width: 100px; height: 50px; background: rgb(255, 255, 0)"></div>' +
			'<div style="position: relative; top: 400px; translate: 400px 0; width: 100px; height: 50px; background: rgb(0, 255, 255)"></div>' +
			'</div>' +
			'<div style="position: absolute; top: 650px; left: 200px; width: 100px; height: 50px; background: rgb(255, 0, 255)"></div>';
		window.scrollTo(0, 500);
		attach();
		await open();
		const shot = find<HTMLCanvasElement>('.shot');
		const scale = Math.min(window.devicePixelRatio, 2);
		const at = (x: number, y: number) => pixel(shot, x * scale, y * scale);
		// In the green box, 408 down the document: the yellow one 300 down it, the cyan one 400 down and 400 right.
		expect(at(20, 211)).toEqual([255, 255, 0]);
		expect(at(20, 205)).toEqual([0, 128, 0]);
		expect(at(450, 311)).toEqual([0, 255, 255]);
		expect(at(450, 305)).toEqual([0, 128, 0]);
		// In the document, 650 down it.
		expect(at(250, 153)).toEqual([255, 0, 255]);
		expect(at(250, 147)).toEqual([0, 128, 0]);
	});

	test('shows what sticks to the window where it sticks, and leaves the page as it was', async () => {
		document.body.insertAdjacentHTML(
			'afterbegin',
			'<header style="position: sticky; top: 0; z-index: 1; height: 40px; background: rgb(255, 0, 0)"></header>'
		);
		window.scrollTo(0, 500);
		attach();
		await open();
		const shot = find<HTMLCanvasElement>('.shot');
		const scale = Math.min(window.devicePixelRatio, 2);
		expect(pixel(shot, 10, 20 * scale)).toEqual([255, 0, 0]);
		expect(pixel(shot, 10, 100 * scale)).toEqual([0, 128, 0]);
		const header = document.querySelector('header')!;
		expect(header.getAttributeNames()).toEqual(['style']);
		expect(header.getBoundingClientRect().top).toBe(0);
	});

	test('shows the window of a page longer than a browser draws in one picture', async () => {
		// 230,400 high, a picture of 295 million pixels, more than a browser's canvas has: Chrome's and Safari's at most
		// 268 million, an iPhone's Safari 16.7 million.
		document.body.innerHTML =
			'<div style="height: 228000px; background: rgb(0, 128, 0)"></div>' +
			'<div style="height: 400px; background: rgb(255, 0, 0)"></div>' +
			'<div style="height: 2000px; background: rgb(0, 0, 255)"></div>';
		window.scrollTo(0, 227900);
		attach();
		await open();
		const shot = find<HTMLCanvasElement>('.shot');
		const scale = Math.min(window.devicePixelRatio, 2);
		expect([shot.width, shot.height]).toEqual([1280 * scale, 800 * scale]);
		expect(pixel(shot, 10, 50 * scale)).toEqual([0, 128, 0]);
		expect(pixel(shot, 10, 300 * scale)).toEqual([255, 0, 0]);
		expect(pixel(shot, 10, 600 * scale)).toEqual([0, 0, 255]);
	});

	test('opens at once on a page of many images, with them in the screenshot', async () => {
		const red = document.createElement('canvas');
		red.width = red.height = 10;
		const context = red.getContext('2d')!;
		context.fillStyle = 'rgb(255, 0, 0)';
		context.fillRect(0, 0, 10, 10);
		// An image at the top, and hundreds of backgrounds, which Safari waited for one after the other.
		document.body.insertAdjacentHTML(
			'afterbegin',
			`<img src="${red.toDataURL()}" alt="" style="display: block; width: 100px; height: 100px">`
		);
		document.body.insertAdjacentHTML(
			'beforeend',
			'<div style="height: 4px; background-image: linear-gradient(rgb(0, 0, 0), rgb(9, 9, 9))"></div>'.repeat(
				300
			)
		);
		attach();
		const started = performance.now();
		await open();
		expect(performance.now() - started).toBeLessThan(4000);
		const shot = find<HTMLCanvasElement>('.shot');
		const scale = Math.min(window.devicePixelRatio, 2);
		expect(pixel(shot, 50 * scale, 50 * scale)).toEqual([255, 0, 0]);
		expect(pixel(shot, 50 * scale, 300 * scale)).toEqual([0, 0, 255]);
	});

	test('takes the screenshot of the app when it has its own', async () => {
		const canvas = document.createElement('canvas');
		canvas.width = 200;
		canvas.height = 125;
		const context = canvas.getContext('2d')!;
		context.fillStyle = 'rgb(255, 0, 0)';
		context.fillRect(0, 0, 200, 125);
		attach({ capture: () => Promise.resolve(canvas) });
		await open();
		const shot = find<HTMLCanvasElement>('.shot');
		expect([shot.width, shot.height]).toEqual([200, 125]);
		expect(pixel(shot, 100, 60)).toEqual([255, 0, 0]);
	});

	test('has the message beside the screenshot in a wide window, under it in a narrow one', async () => {
		attach();
		await open();
		expect(find('.body').classList.contains('wide')).toBe(true);
		const frame = find('.frame').getBoundingClientRect();
		expect(frame.width / frame.height).toBeCloseTo(1280 / 800, 2);
		expect(find('.composer').getBoundingClientRect().left).toBeGreaterThan(frame.right);
		// Beside it, who sends it and the message are as high as the screenshot, the microphone in the message.
		await expect
			.poll(() =>
				Math.round(
					find('.account').getBoundingClientRect().top - find('.frame').getBoundingClientRect().top
				)
			)
			.toBe(0);
		expect(
			find('.field').getBoundingClientRect().bottom - find('.frame').getBoundingClientRect().bottom
		).toBeCloseTo(0, 0);
		expect(find('.field').contains(find('.mic'))).toBe(true);

		await page.viewport(600, 900);
		await expect.poll(() => find('.body').classList.contains('wide')).toBe(false);
		const narrow = find('.frame').getBoundingClientRect();
		expect(find('.composer').getBoundingClientRect().top).toBeGreaterThan(narrow.bottom);
		const card = find('.card').getBoundingClientRect();
		expect(card.bottom).toBeLessThanOrEqual(900 - 32);
	});

	test('puts the focus in the message, on a touch screen only once it is tapped', async () => {
		attach();
		await open();
		expect(root().activeElement).toBe(textarea());
		await userEvent.click(page.elementLocator(find('.cancel')));
		await expect.poll(() => dialog()).toBeNull();

		// A phone's: its keyboard would cover the screenshot.
		const matchMedia = window.matchMedia.bind(window);
		vi.spyOn(window, 'matchMedia').mockImplementation((query) =>
			query === '(hover: none) and (pointer: coarse)'
				? ({ matches: true, media: query } as MediaQueryList)
				: matchMedia(query)
		);
		await open();
		expect(root().activeElement).not.toBe(textarea());
	});

	test('draws on the screenshot and takes the last line back with Undo', async () => {
		attach();
		await open();
		const undo = page.elementLocator(find('.tools .text-button'));
		expect(find<HTMLButtonElement>('.tools .text-button').disabled).toBe(true);
		await userEvent.click(page.elementLocator(find('.ink-button:nth-child(3)')));
		await draw();
		const ink = find<HTMLCanvasElement>('.ink');
		const box = ink.getBoundingClientRect();
		const ratio = ink.width / box.width;
		expect(pixel(ink, box.width * 0.45 * ratio, box.height * 0.4 * ratio)).toEqual([59, 130, 246]);
		expect(find('.hint').classList.contains('hidden')).toBe(true);
		await userEvent.click(undo);
		expect(pixel(ink, box.width * 0.45 * ratio, box.height * 0.4 * ratio)).toEqual([0, 0, 0]);
		expect(find('.hint').classList.contains('hidden')).toBe(false);
	});

	test('closes with Cancel, with Escape and with a click beside it', async () => {
		attach();
		for (const close of [
			() => userEvent.click(page.elementLocator(find('.cancel'))),
			() => userEvent.keyboard('{Escape}'),
			() => userEvent.click(page.elementLocator(find('.barrier')), { position: { x: 10, y: 10 } })
		]) {
			await open();
			expect(document.querySelector('smileyface-feedback')?.hasAttribute('open')).toBe(true);
			await close();
			await expect.poll(() => dialog()).toBeNull();
			expect(document.querySelector('smileyface-feedback')?.hasAttribute('open')).toBe(false);
			expect(smiley().closest('.smiley')?.hasAttribute('hidden')).toBe(false);
		}
	});
});

describe('sending', () => {
	function respond(status: number) {
		return vi.spyOn(window, 'fetch').mockResolvedValue(new Response(null, { status }));
	}

	test('posts the message, the state of the app and the drawn-on screenshot', async () => {
		const fetch = respond(204);
		attach({
			stage: 'development',
			appVersion: '1.2.3',
			buildNumber: '45',
			route: () => '/app/settings',
			user: { id: 'u1', email: 'tester@example.com' }
		});
		await open();
		expect(sendButton().disabled).toBe(true);
		await draw();
		await userEvent.fill(page.elementLocator(textarea()), '  The button is too small.  ');
		await userEvent.click(page.elementLocator(sendButton()));
		await expect.poll(() => dialog()).toBeNull();

		expect(fetch).toHaveBeenCalledOnce();
		const [to, init] = fetch.mock.calls[0]!;
		expect(to).toBe(url);
		expect(init).toMatchObject({ method: 'POST', redirect: 'manual', credentials: 'omit' });
		const form = init!.body as FormData;
		expect([...form.keys()]).toEqual([
			'message',
			'appVersion',
			'buildNumber',
			'stage',
			'platform',
			'osVersion',
			'locale',
			'route',
			'userId',
			'email',
			'sentAt',
			'screenshot'
		]);
		expect(Object.fromEntries([...form].filter(([name]) => name !== 'sentAt'))).toMatchObject({
			message: 'The button is too small.',
			appVersion: '1.2.3',
			buildNumber: '45',
			stage: 'development',
			platform: 'web',
			osVersion: '',
			locale: 'en',
			route: '/app/settings',
			userId: 'u1',
			email: 'tester@example.com'
		});
		expect(form.get('sentAt')).toMatch(/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$/);
		const screenshot = form.get('screenshot') as File;
		expect([screenshot.name, screenshot.type]).toEqual(['screenshot.png', 'image/png']);
		const bitmap = await createImageBitmap(screenshot);
		const scale = Math.min(window.devicePixelRatio, 2);
		expect([bitmap.width, bitmap.height]).toEqual([1280 * scale, 800 * scale]);
	});

	test('sends with Cmd or Ctrl and Enter', async () => {
		const fetch = respond(200);
		attach();
		await open();
		await userEvent.fill(page.elementLocator(textarea()), 'Faster, please.');
		const mac = /Mac/.test(navigator.platform);
		await userEvent.keyboard(mac ? '{Meta>}{Enter}{/Meta}' : '{Control>}{Enter}{/Control}');
		await expect.poll(() => fetch.mock.calls.length).toBe(1);
	});

	test('stays open when it was not sent, says so, and sends again', async () => {
		const fetch = respond(500);
		attach();
		await open();
		await userEvent.fill(page.elementLocator(textarea()), 'Broken.');
		await userEvent.click(page.elementLocator(sendButton()));
		await expect.poll(() => find('.note').textContent).toBe('It could not be sent. Try again.');
		expect(find('.note').hidden).toBe(false);
		expect(dialog()?.open).toBe(true);
		expect(sendButton().disabled).toBe(false);
		fetch.mockResolvedValue(new Response(null, { status: 201 }));
		await userEvent.click(page.elementLocator(sendButton()));
		await expect.poll(() => dialog()).toBeNull();
	});

	test('is there without a url all the same, and sending fails', async () => {
		const fetch = respond(201);
		attach({ url: '' });
		await open();
		await userEvent.fill(page.elementLocator(textarea()), 'Broken.');
		await userEvent.click(page.elementLocator(sendButton()));
		await expect.poll(() => find('.note').textContent).toBe('It could not be sent. Try again.');
		expect(dialog()?.open).toBe(true);
		expect(fetch).not.toHaveBeenCalled();
	});

	test('counts a failed request as not sent', async () => {
		vi.spyOn(window, 'fetch').mockRejectedValue(new TypeError('Failed to fetch'));
		const report = {
			message: 'm',
			appVersion: '',
			buildNumber: '',
			stage: 'staging',
			platform: 'web',
			osVersion: '',
			locale: 'en',
			route: '/',
			user: null,
			sentAt: new Date()
		};
		expect(await sendFeedback(url, report, new Blob())).toBe(false);
	});

	test('leaves the user out without one', () => {
		const fields = reportFields({
			message: 'm',
			appVersion: '1',
			buildNumber: '2',
			stage: 'staging',
			platform: 'web',
			osVersion: '',
			locale: 'en',
			route: '/',
			user: { email: 'only@example.com' },
			sentAt: new Date(Date.UTC(2026, 10, 30, 12, 0, 0, 5))
		});
		expect(fields.map(([name]) => name)).not.toContain('userId');
		expect(fields).toContainEqual(['email', 'only@example.com']);
		expect(fields.at(-1)).toEqual(['sentAt', '2026-11-30T12:00:00.005Z']);
	});
});

describe('dictation', () => {
	test('is unavailable without the speech recognition of the browser', async () => {
		vi.stubGlobal('SpeechRecognition', undefined);
		vi.stubGlobal('webkitSpeechRecognition', undefined);
		attach();
		await open();
		await userEvent.click(page.elementLocator(find('.mic')));
		expect(find('.note').textContent).toBe('Speech recognition is not available.');
	});

	test('puts what was said after the message, and Send waits until it stops', async () => {
		const started: FakeRecognition[] = [];
		class FakeRecognition extends EventTarget {
			continuous = false;
			interimResults = false;
			lang = '';
			onstart: (() => void) | null = null;
			onresult: ((event: { results: { transcript: string }[][] }) => void) | null = null;
			onerror: ((event: { error: string }) => void) | null = null;
			onend: (() => void) | null = null;
			start() {
				started.push(this);
				this.onstart?.();
			}
			stop() {
				this.onend?.();
			}
			abort() {}
		}
		vi.stubGlobal('SpeechRecognition', FakeRecognition);
		attach();
		await open();
		await userEvent.fill(page.elementLocator(textarea()), 'Too small. ');
		await userEvent.click(page.elementLocator(find('.mic')));
		const [recognition] = started;
		expect(recognition!.continuous && recognition!.interimResults).toBe(true);
		expect(recognition!.lang).toBe('en-GB');
		expect(find('.note').textContent).toBe('Listening…');
		expect(find('.mic').getAttribute('aria-label')).toBe('Stop dictating');
		recognition!.onresult?.({
			results: [[{ transcript: 'Make it' }], [{ transcript: ' bigger' }]]
		});
		expect(textarea().value).toBe('Too small. Make it bigger');
		expect(sendButton().disabled).toBe(true);
		await userEvent.click(page.elementLocator(find('.mic')));
		expect(find('.note').hidden).toBe(true);
		expect(sendButton().disabled).toBe(false);
	});
});

describe('the language', () => {
	test('is the page’s: German for de-AT, Turkish for tr-TR, English for fr', () => {
		for (const [lang, title, body] of [
			['de-AT', 'Feedback mit einem Klick', germanTexts.smileyBody],
			['tr-TR', 'Tek tıkla geri bildirim', turkishTexts.smileyBody],
			['fr', 'Feedback, one click away', englishTexts.smileyBody]
		] as const) {
			document.documentElement.lang = lang;
			sessionStorage.clear();
			reattach({ intro: true });
			expect(find('.intro-title').textContent, lang).toBe(title);
			expect(find('.intro-body').textContent, lang).toBe(body);
		}
		expect(englishTexts.smileyBody).toBe(
			'Click the smiley to share feedback with your team, directly on smileyface.dev.'
		);
	});

	test('is the browser’s on a page without one, and the locale given before both', () => {
		document.documentElement.lang = '';
		vi.spyOn(navigator, 'language', 'get').mockReturnValue('de-CH');
		attach();
		expect(smiley().getAttribute('aria-label')).toBe('Feedback senden');
		reattach({ locale: 'tr' });
		expect(smiley().getAttribute('aria-label')).toBe('Geri bildirim gönder');
	});

	test('changes with the page’s', async () => {
		attach();
		expect(smiley().getAttribute('aria-label')).toBe('Send feedback');
		document.documentElement.lang = 'de';
		await expect.poll(() => smiley().getAttribute('aria-label')).toBe('Feedback senden');
		await open();
		expect(find('.cancel').textContent).toBe('Abbrechen');
	});

	test('has every text in English, German and Turkish', () => {
		for (const texts of [englishTexts, germanTexts, turkishTexts]) {
			expect(Object.keys(texts).sort()).toEqual(Object.keys(englishTexts).sort());
			for (const [key, text] of Object.entries(texts) as [string, string][])
				expect(text.trim(), key).not.toBe('');
		}
		expect(textsForLanguage('de_CH')).toBe(germanTexts);
		expect(textsForLanguage('TR')).toBe(turkishTexts);
		expect(textsForLanguage('pt-BR')).toBe(englishTexts);
	});
});

test('says what the app gives it to say, over the texts of the language', async () => {
	document.documentElement.lang = 'de';
	attach({ texts: { title: 'Rückmeldung', send: 'Abschicken', open: 'Rückmeldung geben' } });
	expect(smiley().getAttribute('aria-label')).toBe('Rückmeldung geben');
	await open();
	expect(find('.title').textContent).toBe('Rückmeldung');
	expect(find('.send').textContent).toBe('Abschicken');
	expect(find('.cancel').textContent).toBe('Abbrechen');
	feedback!.update({ texts: { open: 'Feedback geben' } });
	expect(smiley().getAttribute('aria-label')).toBe('Feedback geben');
});

test('has the colors of smileyface, light and dark', () => {
	attach();
	const sheet = [
		...root().adoptedStyleSheets,
		...[...root().querySelectorAll('style')].map((s) => s.sheet!)
	][0]!;
	const rules = [...sheet.cssRules];
	const light = (
		rules.find(
			(rule) => rule instanceof CSSStyleRule && rule.selectorText === ':host'
		) as CSSStyleRule
	).style;
	const darkRule = rules.find(
		(rule) =>
			rule instanceof CSSMediaRule && rule.conditionText.includes('prefers-color-scheme: dark')
	) as CSSMediaRule;
	const dark = (darkRule.cssRules[0] as CSSStyleRule).style;
	const value = (style: CSSStyleDeclaration, name: string) => style.getPropertyValue(name).trim();
	expect(
		['--background', '--surface', '--text', '--muted', '--line', '--accent', '--error'].map(
			(name) => value(light, name)
		)
	).toEqual(['#fbfaf6', '#ffffff', '#141414', '#5c5c62', '#e4dfd2', '#ffc93c', '#d92d20']);
	expect(
		['--background', '--surface', '--text', '--muted', '--line', '--on-accent', '--error'].map(
			(name) => value(dark, name)
		)
	).toEqual(['#0a0a0b', '#111113', '#ededef', '#a1a1a6', '#232326', '#0a0a0b', '#ff6467']);
});

test('takes everything off the page when detached', async () => {
	const attached = attach();
	await open();
	attached.detach();
	expect(document.querySelector('smileyface-feedback')).toBeNull();
	feedback = null;
});

describe('signing in', () => {
	const ada = {
		token: 'sff1.ada.signature',
		expiresAt: '2099-01-01T00:00:00.000Z',
		account: { id: 'ada-id', email: 'ada@example.com', name: 'Ada Lovelace', avatarUrl: null }
	};
	const kept = 'smileyface-feedback:feedback-token';

	/** The smileyface api of the feedback URL: the answer of each path, and the feedback 201. */
	function api(answers: Record<string, Response | (() => Response)>) {
		return vi.spyOn(window, 'fetch').mockImplementation((input) => {
			const path = new URL(input instanceof Request ? input.url : input).pathname;
			const answer = answers[path];
			if (answer) return Promise.resolve(typeof answer === 'function' ? answer() : answer.clone());
			return Promise.resolve(new Response(null, { status: 201 }));
		});
	}

	const feedbackPath = new URL(url).pathname;
	const panel = () => find('.account');
	const input = () => find<HTMLInputElement>('.account-input');
	const go = () => find<HTMLButtonElement>('.account-go');
	const action = () => find<HTMLButtonElement>('.account-action');

	/** Opens the sign-in and asks for a code to [email]. */
	async function askForCode(email = 'ada@example.com') {
		await userEvent.click(page.elementLocator(action()));
		await userEvent.fill(page.elementLocator(input()), email);
		await userEvent.click(page.elementLocator(go()));
	}

	test('shows Anonymous, without signing in unless enableLogin', async () => {
		attach();
		await open();

		expect(panel().textContent).toBe('Anonymous');
		expect(root().querySelector('.account-action')).toBeNull();
	});

	test('signs in at the feedback url with the code that was emailed, then sends as the account', async () => {
		const fetch = api({
			[`${feedbackPath}/code`]: new Response(null, { status: 204 }),
			[`${feedbackPath}/session`]: Response.json(ada)
		});
		attach({ enableLogin: true, user: { id: 'app-user', email: 'app@example.com' } });
		await open();
		expect(panel().textContent).toContain('Anonymous');

		await userEvent.click(page.elementLocator(action()));
		expect(go().disabled).toBe(true);
		await userEvent.fill(page.elementLocator(input()), 'ada@example.com');
		await userEvent.click(page.elementLocator(go()));
		await expect.poll(() => input().placeholder).toBe('Code');
		await userEvent.fill(page.elementLocator(input()), '123456');
		await userEvent.click(page.elementLocator(go()));
		await expect.poll(() => panel().textContent).toContain('Ada Lovelace');
		expect(find('.avatar').textContent).toBe('AL');
		expect(action().textContent).toBe('Sign out');

		const feedbackUrl = new URL(url);
		const at = (step: string) => {
			const address = new URL(url);
			address.pathname = `${feedbackUrl.pathname}/${step}`;
			return address.href;
		};
		const [codeTo, codeInit] = fetch.mock.calls[0]!;
		expect(codeTo).toBe(at('code'));
		expect(JSON.parse(codeInit!.body as string)).toEqual({ email: 'ada@example.com' });
		expect(fetch.mock.calls[1]![0]).toBe(at('session'));
		expect(JSON.parse(fetch.mock.calls[1]![1]!.body as string)).toEqual({
			email: 'ada@example.com',
			code: '123456'
		});
		expect(JSON.parse(localStorage.getItem(kept)!)).toEqual(ada);

		await userEvent.fill(page.elementLocator(textarea()), 'The logo is blurry.');
		await userEvent.click(page.elementLocator(sendButton()));
		await expect.poll(() => dialog()).toBeNull();
		const [to, init] = fetch.mock.calls[2]!;
		expect(to).toBe(url);
		expect(init!.headers).toEqual({ authorization: 'Bearer sff1.ada.signature' });
		const form = init!.body as FormData;
		expect(form.get('userId')).toBe('ada-id');
		expect(form.get('email')).toBe('ada@example.com');

		// Signed in on the next page too, until it signs out.
		reattach({ enableLogin: true });
		await open();
		expect(panel().textContent).toContain('Ada Lovelace');
		await userEvent.click(page.elementLocator(action()));
		expect(panel().textContent).toContain('Anonymous');
		expect(localStorage.getItem(kept)).toBeNull();
	});

	test('says when no account has the email, when the code is wrong, and after too many tries', async () => {
		api({
			[`${feedbackPath}/code`]: () => new Response(null, { status: 404 }),
			[`${feedbackPath}/session`]: () => new Response(null, { status: 401 })
		});
		attach({ enableLogin: true });
		await open();
		await askForCode('nobody@example.com');
		await expect
			.poll(() => panel().textContent)
			.toContain('There is no smileyface account with this email.');

		vi.restoreAllMocks();
		api({ [`${feedbackPath}/code`]: () => new Response(null, { status: 429 }) });
		await userEvent.click(page.elementLocator(go()));
		await expect.poll(() => panel().textContent).toContain('Too many tries.');

		vi.restoreAllMocks();
		api({
			[`${feedbackPath}/code`]: new Response(null, { status: 204 }),
			[`${feedbackPath}/session`]: () => new Response(null, { status: 401 })
		});
		await userEvent.click(page.elementLocator(go()));
		await expect.poll(() => input().placeholder).toBe('Code');
		await userEvent.fill(page.elementLocator(input()), '000000');
		await userEvent.click(page.elementLocator(go()));
		await expect.poll(() => panel().textContent).toContain('The code is wrong or has expired.');
	});

	test("says when the account isn't one of the project's", async () => {
		api({
			[`${feedbackPath}/code`]: new Response(null, { status: 204 }),
			[`${feedbackPath}/session`]: () => Response.json({ error: 'not_member' }, { status: 403 })
		});
		attach({ enableLogin: true });
		await open();
		await askForCode('outsider@example.com');
		await expect.poll(() => input().placeholder).toBe('Code');
		await userEvent.fill(page.elementLocator(input()), '123456');
		await userEvent.click(page.elementLocator(go()));
		await expect
			.poll(() => panel().textContent)
			.toContain("This account isn't part of this project.");
		expect(localStorage.getItem(kept)).toBeNull();
	});

	test('signs out when the token ended, and sends anonymously, without renewing it', async () => {
		localStorage.setItem(kept, JSON.stringify({ ...ada, expiresAt: '2000-01-01T00:00:00.000Z' }));
		const fetch = api({});
		attach({ enableLogin: true });
		await open();
		expect(panel().textContent).toContain('Anonymous');
		await userEvent.fill(page.elementLocator(textarea()), 'Anonymous now');
		await userEvent.click(page.elementLocator(sendButton()));
		await expect.poll(() => dialog()).toBeNull();
		expect(fetch.mock.calls).toHaveLength(1);
		expect(fetch.mock.calls[0]![1]!.headers).toEqual({});
		expect(localStorage.getItem(kept)).toBeNull();
	});

	test('forgets a whole session of smileyface that a build before kept', async () => {
		localStorage.setItem(
			'smileyface-feedback:account',
			JSON.stringify({
				accessToken: 'access-1',
				refreshToken: 'refresh-1',
				expiresAt: ada.expiresAt,
				account: ada.account
			})
		);
		api({});
		attach({ enableLogin: true });
		await open();
		expect(panel().textContent).toContain('Anonymous');
		expect(localStorage.getItem('smileyface-feedback:account')).toBeNull();
	});
});
