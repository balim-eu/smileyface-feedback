import { Dictation } from './dictation';
import { Drawing, inks, paintStrokes, renderPng } from './drawing';
import type { SmileyfaceFeedbackTexts } from './texts';

/** The width of the dialog's content from which the message goes beside the screenshot. */
const wide = 760;

/** The width of the message beside the screenshot, which is as high as the screenshot there. */
const composerWidth = 340;

/** The gap between the screenshot and the message beside it. */
const columnGap = 24;

/** The lines the message shows at least and grows to under the screenshot. */
const narrowLines = [3, 6] as const;

const duration = 320;
const easeOutCubic = 'cubic-bezier(0.33, 1, 0.68, 1)';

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
export class FeedbackDialog {
	private readonly dialog = element('dialog', 'dialog');
	private readonly barrier = element('div', 'barrier');
	private readonly card = element('div', 'card');
	private readonly back = element('div', 'back');
	private readonly header = element('header', 'header');
	private readonly closeButton = element('button', 'close');
	private readonly body = element('div', 'body');
	private readonly frame = element('div', 'frame');
	private readonly shot = element('canvas', 'shot');
	private readonly overlay = element('div', 'overlay');
	private readonly ink = element('canvas', 'ink');
	private readonly hint = element('div', 'hint');
	private readonly edge = element('div', 'edge');
	private readonly tools = element('div', 'tools');
	private readonly inkButtons: [HTMLButtonElement, string][];
	private readonly undoButton = element('button', 'text-button');
	private readonly composer = element('div', 'composer');
	private readonly field = element('div', 'field');
	private readonly note = element('p', 'note');
	private readonly textarea = element('textarea', '');
	private readonly mic = element('button', 'mic');
	private readonly footer = element('footer', 'footer');
	private readonly cancelButton = element('button', 'text-button cancel');
	private readonly sendButton = element('button', 'send');
	private readonly sendLabel = element('span', '');
	private readonly mac = /Mac|iPhone|iPad|iPod/.test(navigator.platform || navigator.userAgent);

	private readonly drawing = new Drawing();
	private readonly dictation = new Dictation(() => this.render());
	private color: string = inks[0];
	private sending = false;
	private failed = false;
	private closing = false;
	private disposed = false;
	private animations: Animation[] = [];

	constructor(private readonly options: DialogOptions) {
		const { texts, screenshot } = options;
		const title = element('h2', 'title', texts.title);
		title.id = 'title';
		this.dialog.setAttribute('aria-labelledby', title.id);
		this.closeButton.setAttribute('aria-label', texts.close);
		this.closeButton.append(icon('0 0 14 14', ['path', { d: 'M0 0L14 14M14 0L0 14' }]));
		this.header.append(title, this.closeButton);

		this.shot.width = screenshot.width;
		this.shot.height = screenshot.height;
		this.shot.getContext('2d')?.drawImage(screenshot, 0, 0);
		this.shot.setAttribute('aria-hidden', 'true');
		this.hint.append(element('span', '', texts.hint));
		this.overlay.append(this.ink, this.hint);
		this.frame.append(this.shot, this.overlay, this.edge);

		this.inkButtons = inks.map((color) => {
			const button = element('button', 'ink-button', element('span', ''));
			button.style.setProperty('--ink', color);
			button.setAttribute('aria-label', color);
			button.addEventListener('click', () => {
				this.color = color;
				this.render();
			});
			return [button, color];
		});
		this.undoButton.textContent = texts.undo;
		this.tools.append(
			...this.inkButtons.map(([button]) => button),
			element('span', 'divider'),
			this.undoButton
		);
		const column = element('div', 'column', this.frame, this.tools);

		this.note.setAttribute('aria-live', 'polite');
		this.textarea.placeholder = texts.message;
		this.textarea.setAttribute('aria-label', texts.message);
		this.textarea.autocapitalize = 'sentences';
		// The message fills the field; below it, inside, what went wrong or that it listens, and the microphone.
		this.field.append(this.textarea, element('div', 'field-bar', this.note, this.mic));
		this.composer.append(options.account, this.field);
		this.body.append(column, this.composer);

		const keys = element(
			'span',
			'keys',
			...(this.mac ? ['⌘', 'Return'] : ['Ctrl', 'Enter']).map((key) => element('kbd', '', key))
		);
		keys.setAttribute('aria-hidden', 'true');
		this.cancelButton.textContent = texts.cancel;
		this.sendButton.append(this.sendLabel);
		this.footer.append(keys, element('span', 'spacer'), this.cancelButton, this.sendButton);

		this.card.append(this.back, this.header, this.body, this.footer);
		this.dialog.append(this.barrier, this.card);
		for (const button of this.dialog.querySelectorAll('button')) button.type = 'button';

		this.closeButton.addEventListener('click', this.dismiss);
		this.cancelButton.addEventListener('click', this.dismiss);
		this.barrier.addEventListener('click', this.dismiss);
		this.sendButton.addEventListener('click', () => void this.send());
		this.undoButton.addEventListener('click', () => {
			this.drawing.undo();
			this.render();
		});
		this.mic.addEventListener('click', this.dictate);
		this.textarea.addEventListener('input', () => this.render());
		this.ink.addEventListener('pointerdown', this.onInkDown);
		this.ink.addEventListener('pointermove', this.onInkMove);
		this.dialog.addEventListener('keydown', this.onKeyDown);
		// Escape: closed like Cancel, unless it is sending.
		this.dialog.addEventListener('cancel', (event) => {
			event.preventDefault();
			this.dismiss();
		});
		// Closed by the browser after all, e.g. Escape twice in Chrome.
		this.dialog.addEventListener('close', () => this.dispose());
		window.addEventListener('resize', this.layout);

		options.root.append(this.dialog);
		this.dialog.showModal();
		this.render();
		void this.transition(true).then(() => {
			// The message is what the tester starts with, but on a touch screen not before they tap it: its keyboard would
			// cover the screenshot.
			if (!this.closing && !touchScreen()) this.textarea.focus({ preventScroll: true });
		});
	}

	/** Sizes the screenshot again, e.g. once what is above the message changed. */
	relayout(): void {
		this.layout();
	}

	/** Takes the dialog away at once, without a word. */
	dispose(): void {
		if (this.disposed) return;
		this.disposed = true;
		this.dictation.dispose();
		window.removeEventListener('resize', this.layout);
		for (const animation of this.animations) animation.cancel();
		if (this.dialog.open) this.dialog.close();
		this.dialog.remove();
		this.options.screenshot.close();
		this.options.onClosed();
	}

	private get canSend(): boolean {
		return !this.sending && !this.dictation.listening && this.textarea.value.trim() !== '';
	}

	/** Closes the dialog without sending, unless it is sending. */
	private readonly dismiss = (): void => {
		if (!this.sending) void this.close();
	};

	/** Zooms the screenshot back out into the app, and the dialog goes. */
	private async close(): Promise<void> {
		if (this.closing) return;
		this.closing = true;
		this.dictation.dispose();
		await this.transition(false);
		this.dispose();
	}

	private async send(): Promise<void> {
		if (!this.canSend) return;
		this.sending = true;
		this.failed = false;
		this.render();
		const message = this.textarea.value.trim();
		const sent = await renderPng(this.options.screenshot, this.drawing.strokes)
			.then((png) => this.options.send(message, png))
			.catch(() => false);
		if (this.disposed) return;
		if (sent) {
			// It stays sending while it closes.
			await this.close();
			return;
		}
		this.sending = false;
		this.failed = true;
		this.render();
	}

	private readonly dictate = (): void => {
		if (this.dictation.listening) {
			this.dictation.stop();
			return;
		}
		this.dictation.start(this.textarea.value, this.options.lang, (text) => {
			this.textarea.value = text;
			this.textarea.setSelectionRange(text.length, text.length);
			this.render();
		});
	};

	private readonly onKeyDown = (event: KeyboardEvent): void => {
		if (event.key !== 'Enter' || !(this.mac ? event.metaKey : event.ctrlKey)) return;
		event.preventDefault();
		void this.send();
	};

	/** The point of [event] on the screenshot, from 0 to 1 of its width and height. */
	private pointOf(event: PointerEvent): [number, number] {
		const box = this.ink.getBoundingClientRect();
		return [(event.clientX - box.left) / box.width, (event.clientY - box.top) / box.height];
	}

	private readonly onInkDown = (event: PointerEvent): void => {
		if (this.sending || this.closing || event.button !== 0) return;
		this.ink.setPointerCapture(event.pointerId);
		this.drawing.start(...this.pointOf(event), this.color);
		this.render();
	};

	private readonly onInkMove = (event: PointerEvent): void => {
		if (!this.ink.hasPointerCapture(event.pointerId)) return;
		const coalesced = event.getCoalescedEvents?.() ?? [];
		for (const each of coalesced.length > 0 ? coalesced : [event]) {
			this.drawing.extend(...this.pointOf(each));
		}
		this.paintInk();
	};

	/** Shows the state: what can be pressed, the ink, the note under the message, the label of Send. */
	private render(): void {
		if (this.disposed) return;
		const { texts } = this.options;
		const { sending } = this;
		const { listening, unavailable } = this.dictation;
		this.closeButton.disabled = this.cancelButton.disabled = sending;
		for (const [button, color] of this.inkButtons) {
			button.disabled = sending;
			button.setAttribute('aria-pressed', String(color === this.color));
		}
		this.undoButton.disabled = sending || this.drawing.isEmpty;
		this.ink.classList.toggle('enabled', !sending);
		this.hint.classList.toggle('hidden', !this.drawing.isEmpty);
		this.textarea.readOnly = sending;
		this.mic.disabled = sending;
		this.mic.classList.toggle('listening', listening);
		this.mic.setAttribute('aria-label', listening ? texts.stopDictating : texts.dictate);
		this.mic.replaceChildren(
			listening
				? icon('0 0 20 20', [
						'rect',
						{
							x: '5',
							y: '5',
							width: '10',
							height: '10',
							rx: '2',
							fill: 'currentColor',
							stroke: 'none'
						}
					])
				: icon(
						'0 0 20 20',
						['rect', { x: '7', y: '1.6', width: '6', height: '10', rx: '3' }],
						['path', { d: 'M16 9.8A6 5 0 0 1 4 9.8M10 14.8V18.4' }]
					)
		);
		const note = this.failed
			? texts.failed
			: listening
				? texts.listening
				: unavailable
					? texts.speechUnavailable
					: '';
		this.note.textContent = note;
		this.note.hidden = note === '';
		this.note.classList.toggle('error', this.failed);
		this.sendButton.disabled = !this.canSend;
		this.sendLabel.textContent = sending ? texts.sending : texts.send;
		this.layout();
	}

	/**
	 * Sizes the screenshot to the room the dialog has in the window: beside the message from a content width of 760,
	 * the message as high as the screenshot, else above it; as big as fits without changing its proportions.
	 */
	private readonly layout = (): void => {
		if (this.disposed) return;
		const card = getComputedStyle(this.card);
		const dialog = getComputedStyle(this.dialog);
		const content =
			this.card.clientWidth - parseFloat(card.paddingLeft) - parseFloat(card.paddingRight);
		const isWide = content >= wide;
		this.body.classList.toggle('wide', isWide);
		if (isWide) this.fill();
		else this.grow(narrowLines);
		const height =
			Math.min(
				760,
				this.dialog.clientHeight - parseFloat(dialog.paddingTop) - parseFloat(dialog.paddingBottom)
			) -
			parseFloat(card.paddingTop) -
			parseFloat(card.paddingBottom) -
			this.header.offsetHeight -
			this.footer.offsetHeight -
			2 * 16 -
			this.tools.offsetHeight -
			14;
		const room = isWide
			? { width: content - columnGap - composerWidth, height }
			: { width: content, height: height - 14 - this.composer.offsetHeight };
		const { width: w, height: h } = this.options.screenshot;
		const width = Math.max(0, Math.min(room.width, (room.height * w) / h));
		this.frame.style.width = `${width}px`;
		this.frame.style.height = `${(width * h) / w}px`;
		// Beside the screenshot, the account and the message are as high as it, the message high enough for a few lines.
		const account = this.options.account.offsetHeight + 12;
		this.field.style.height = isWide ? `${Math.max(200, (width * h) / w - account)}px` : '';
		this.paintInk();
	};

	/** Lets the message fill the field, scrolling when it is longer. */
	private fill(): void {
		this.textarea.style.height = '';
		this.textarea.style.overflowY = 'auto';
	}

	/** Makes the message as high as its text, from [min] to [max] lines, scrolling beyond. */
	private grow([min, max]: readonly [number, number]): void {
		const lineHeight = parseFloat(getComputedStyle(this.textarea).lineHeight);
		this.textarea.style.height = '0';
		const text = this.textarea.scrollHeight;
		this.textarea.style.height = `${Math.min(max * lineHeight, Math.max(min * lineHeight, text))}px`;
		this.textarea.style.overflowY = text > max * lineHeight ? 'auto' : 'hidden';
	}

	/** Draws the lines on the screenshot at the resolution of the screen. */
	private paintInk(): void {
		const ratio = window.devicePixelRatio || 1;
		const width = Math.round(this.frame.clientWidth * ratio);
		const height = Math.round(this.frame.clientHeight * ratio);
		if (this.ink.width !== width || this.ink.height !== height) {
			this.ink.width = width;
			this.ink.height = height;
		}
		const context = this.ink.getContext('2d');
		if (!context) return;
		context.clearRect(0, 0, width, height);
		paintStrokes(context, this.drawing.strokes, width, height);
	}

	/**
	 * Brings the dialog in, or takes it out: the screenshot zooms from where the app is in the window into its frame,
	 * or back, while the barrier, the card and what is on it fade in and rise, or fade out and sink.
	 */
	private async transition(entering: boolean): Promise<void> {
		for (const animation of this.animations) animation.cancel();
		const to = this.frame.getBoundingClientRect();
		const from = this.options.origin();
		if (to.width === 0 || to.height === 0) return;
		const scale = from.width / to.width;
		const zoomed = `translate(${from.left - to.left}px, ${from.top - to.top}px) scale(${scale}, ${from.height / to.height})`;
		const timing: KeyframeAnimationOptions = {
			duration: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 0 : duration,
			easing: easeOutCubic,
			fill: 'both',
			direction: entering ? 'normal' : 'reverse'
		};
		const fade: Keyframe[] = [{ opacity: 0 }, { opacity: 1 }];
		const rise: Keyframe[] = [
			{ opacity: 0, transform: 'translateY(4%)' },
			{ opacity: 1, transform: 'none' }
		];
		this.animations = [
			this.barrier.animate(fade, { ...timing, easing: 'ease' }),
			this.back.animate(fade, timing),
			this.overlay.animate(fade, timing),
			this.edge.animate(fade, timing),
			...[this.header, this.tools, this.composer, this.footer].map((part) =>
				part.animate(rise, timing)
			),
			this.frame.animate(
				[
					{
						transform: zoomed,
						borderRadius: `${40 / scale}px`,
						boxShadow: '0 4px 16px transparent'
					},
					{ transform: 'none', borderRadius: '16px', boxShadow: '0 4px 16px var(--frame-shadow)' }
				],
				timing
			)
		];
		await Promise.all(this.animations.map((animation) => animation.finished)).catch(
			() => undefined
		);
	}
}

/** A new element of [tag] with [className] and [children]. */
function element<K extends keyof HTMLElementTagNameMap>(
	tag: K,
	className: string,
	...children: (Node | string)[]
): HTMLElementTagNameMap[K] {
	const node = document.createElement(tag);
	if (className) node.className = className;
	node.append(...children);
	return node;
}

/** An icon of [viewBox] drawn by [shapes]: round lines of 2 in the color of the text, unless a shape says else. */
function icon(viewBox: string, ...shapes: [string, Record<string, string>][]): SVGSVGElement {
	const namespace = 'http://www.w3.org/2000/svg';
	const svg = document.createElementNS(namespace, 'svg');
	for (const [key, value] of Object.entries({
		viewBox,
		fill: 'none',
		stroke: 'currentColor',
		'stroke-width': '2',
		'stroke-linecap': 'round',
		'aria-hidden': 'true'
	})) {
		svg.setAttribute(key, value);
	}
	for (const [name, attributes] of shapes) {
		const shape = document.createElementNS(namespace, name);
		for (const [key, value] of Object.entries(attributes)) shape.setAttribute(key, value);
		svg.append(shape);
	}
	return svg;
}

/** Whether the tester has a touch screen and no mouse, a phone's or a tablet's. */
function touchScreen(): boolean {
	return window.matchMedia('(hover: none) and (pointer: coarse)').matches;
}
