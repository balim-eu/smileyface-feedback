import { corner, isCorner, readPosition, writePosition, type Position } from './store';
import type { SmileyfaceFeedbackTexts } from './texts';

/** The side of the smiley, a square with its corners rounded as iOS rounds an icon's. */
const size = 48;

/** How close the smiley comes to the edges of the window. */
const margin = 20;

/** One round of the smiley: a pulse, its sparkles twinkling, a blink. */
const period = 4200;

/** The canvas around the smiley, big enough for its pulse and sparkles. */
const canvasSize = 96;

/**
 * How far the pointer goes before a press becomes a drag: a mouse's, and a finger's or a pen's, which moves further
 * when it only taps.
 */
const slop = { mouse: 3, touch: 10 };

/**
 * The diameter of the button that puts the smiley back into its corner, a badge at its bottom right, and how far its
 * center is right of and below the smiley's.
 */
const resetSize = 24;
const resetOffset = 22;

/** How far the badge reaches beyond the smiley's right and bottom edges. */
const resetOverhang = resetOffset + resetSize / 2 - size / 2;

const accent = '#FFC93C';
const onAccent = '#141414';

/**
 * The smiley, always over the app: it pulses and twinkles, the tester drags it anywhere in the window, and a click,
 * Enter or Space opens the feedback. Where the tester puts it stays for the next pages; away from its corner, a badge
 * at its bottom right, which moves with it, puts it back.
 */
export class Smiley {
	private readonly element: HTMLElement;
	private readonly button: HTMLButtonElement;
	private readonly canvas: HTMLCanvasElement;
	private readonly label: HTMLElement;
	private readonly resetButton: HTMLButtonElement;
	private readonly motion = window.matchMedia('(prefers-reduced-motion: reduce)');
	private readonly start = performance.now();

	/** Where the smiley is, from 0 to 1 of the room it has: where the tester put it, else the bottom right. */
	private at: Position = readPosition();
	private hovered = false;
	private focused = false;
	private dragging = false;
	/** Where the pointer pressed the smiley, from its top left, until it is let go. */
	private grab: {
		x: number;
		y: number;
		pointer: number;
		clientX: number;
		clientY: number;
		slop: number;
	} | null = null;
	/** Whether the press that ends now dragged, so its click opens nothing. */
	private dragged = false;
	private frame = 0;

	constructor(
		root: ShadowRoot,
		texts: SmileyfaceFeedbackTexts,
		private readonly onOpen: () => void
	) {
		this.element = document.createElement('div');
		this.element.className = 'smiley';
		this.label = document.createElement('div');
		this.label.className = 'label';
		this.label.setAttribute('aria-hidden', 'true');
		this.button = document.createElement('button');
		this.button.type = 'button';
		this.button.className = 'face';
		this.canvas = document.createElement('canvas');
		this.canvas.setAttribute('aria-hidden', 'true');
		this.button.append(this.canvas);
		this.resetButton = document.createElement('button');
		this.resetButton.type = 'button';
		this.resetButton.className = 'reset';
		this.resetButton.append(cornerIcon());
		// The badge over the smiley.
		this.element.append(this.label, this.button, this.resetButton);
		root.append(this.element);
		this.setTexts(texts);

		this.button.addEventListener('click', this.onClick);
		this.button.addEventListener('pointerdown', this.onPointerDown);
		this.button.addEventListener('pointermove', this.onPointerMove);
		this.button.addEventListener('pointerup', this.onPointerEnd);
		this.button.addEventListener('pointercancel', this.onPointerEnd);
		this.button.addEventListener('pointerenter', this.onPointerEnter);
		this.button.addEventListener('pointerleave', this.onPointerLeave);
		this.button.addEventListener('focus', this.onFocusChange);
		this.button.addEventListener('blur', this.onFocusChange);
		this.resetButton.addEventListener('click', this.reset);
		this.button.addEventListener('transitionend', this.onReturned);
		window.addEventListener('resize', this.place);
		this.motion.addEventListener('change', this.animate);
		this.place();
		this.animate();
	}

	setTexts(texts: SmileyfaceFeedbackTexts): void {
		this.label.textContent = texts.title;
		this.button.setAttribute('aria-label', texts.open);
		this.resetButton.setAttribute('aria-label', texts.reset);
		this.resetButton.title = texts.reset;
	}

	/** Where the smiley is in the window, its top left, as it is drawn without being lifted. */
	private topLeft(): { left: number; top: number } {
		const room = this.room();
		return { left: margin + this.at.x * room.width, top: margin + this.at.y * room.height };
	}

	show(): void {
		this.element.hidden = false;
		this.place();
		this.animate();
	}

	/** Takes the smiley out of the window, e.g. while the feedback is open. */
	hide(): void {
		this.element.hidden = true;
		this.hovered = this.focused = this.dragging = false;
		cancelAnimationFrame(this.frame);
	}

	focus(): void {
		this.button.focus({ preventScroll: true });
	}

	destroy(): void {
		this.hide();
		window.removeEventListener('resize', this.place);
		this.motion.removeEventListener('change', this.animate);
		this.element.remove();
	}

	/** The room the smiley moves in, the window without the margins and the smiley itself. */
	private room(): { width: number; height: number } {
		return {
			width: Math.max(0, window.innerWidth - size - 2 * margin),
			height: Math.max(0, window.innerHeight - size - 2 * margin)
		};
	}

	/**
	 * Puts the smiley where it is in the window, away from its corner the badge that puts it back at its bottom right,
	 * and its label toward the middle of the window.
	 */
	private readonly place = (): void => {
		const { left, top } = this.topLeft();
		const onRight = left + size / 2 > window.innerWidth / 2;
		const away = !isCorner(this.at);
		this.button.style.left = `${left}px`;
		this.button.style.top = `${top}px`;
		this.resetButton.hidden = !away;
		this.resetButton.style.left = `${left + size / 2 + resetOffset - resetSize / 2}px`;
		this.resetButton.style.top = `${top + size / 2 + resetOffset - resetSize / 2}px`;
		const gap = 10 + (away && !onRight ? resetOverhang : 0);
		this.label.style.top = `${top + size / 2}px`;
		this.label.style.left = onRight ? '' : `${left + size + gap}px`;
		this.label.style.right = onRight ? `${window.innerWidth - left + gap}px` : '';
		this.restyle();
	};

	/** The scale and the label of the pointer on it, the keyboard's focus or a drag. */
	private restyle(): void {
		const lifted = this.hovered || this.focused;
		this.button.dataset.state = this.dragging ? 'dragging' : lifted ? 'lifted' : '';
		this.label.classList.toggle('shown', lifted && !this.dragging);
	}

	/** Puts the smiley back into its corner, gliding there, and forgets where it was. */
	private readonly reset = (): void => {
		this.at = corner;
		writePosition(corner);
		if (!this.motion.matches) this.button.classList.add('returning');
		this.place();
		this.focus();
	};

	private readonly onReturned = (event: TransitionEvent): void => {
		if (event.propertyName === 'top' || event.propertyName === 'left') {
			this.button.classList.remove('returning');
		}
	};

	private readonly onClick = (event: MouseEvent): void => {
		// A click of the keyboard has no detail, and no drag before it.
		if (this.dragged && event.detail !== 0) {
			this.dragged = false;
			return;
		}
		this.onOpen();
	};

	private readonly onPointerDown = (event: PointerEvent): void => {
		if (event.button !== 0) return;
		// Where it was grabbed on the smiley as it is, not as it is scaled while the pointer is on it.
		this.grab = {
			x: event.clientX - this.button.offsetLeft,
			y: event.clientY - this.button.offsetTop,
			pointer: event.pointerId,
			clientX: event.clientX,
			clientY: event.clientY,
			slop: event.pointerType === 'mouse' ? slop.mouse : slop.touch
		};
		this.dragged = false;
		this.button.setPointerCapture(event.pointerId);
	};

	private readonly onPointerMove = (event: PointerEvent): void => {
		const grab = this.grab;
		if (!grab || grab.pointer !== event.pointerId) return;
		if (
			!this.dragging &&
			Math.abs(event.clientX - grab.clientX) + Math.abs(event.clientY - grab.clientY) <= grab.slop
		) {
			return;
		}
		this.dragging = this.dragged = true;
		// The smiley under the pointer, held where it was grabbed.
		const room = this.room();
		const fraction = (to: number, length: number) =>
			length === 0 ? 0 : Math.min(1, Math.max(0, (to - margin) / length));
		this.at = {
			x: fraction(event.clientX - grab.x, room.width),
			y: fraction(event.clientY - grab.y, room.height)
		};
		this.place();
	};

	private readonly onPointerEnd = (event: PointerEvent): void => {
		if (this.grab?.pointer !== event.pointerId) return;
		this.grab = null;
		if (this.dragging) writePosition(this.at);
		this.dragging = false;
		this.place();
	};

	private readonly onPointerEnter = (event: PointerEvent): void => {
		if (event.pointerType !== 'mouse') return;
		this.hovered = true;
		this.restyle();
	};

	private readonly onPointerLeave = (): void => {
		this.hovered = false;
		this.restyle();
	};

	private readonly onFocusChange = (): void => {
		this.focused = this.button.matches(':focus-visible');
		this.restyle();
	};

	/** Draws the smiley at the phase of its round, every frame unless the system reduces motion. */
	private readonly animate = (): void => {
		cancelAnimationFrame(this.frame);
		if (this.element.hidden) return;
		const still = this.motion.matches;
		const phase = still ? 0 : ((performance.now() - this.start) % period) / period;
		this.paint(phase);
		if (!still) this.frame = requestAnimationFrame(this.animate);
	};

	private paint(phase: number): void {
		const ratio = window.devicePixelRatio || 1;
		const pixels = Math.round(canvasSize * ratio);
		if (this.canvas.width !== pixels) this.canvas.width = this.canvas.height = pixels;
		const context = this.canvas.getContext('2d');
		if (!context) return;
		context.setTransform(ratio, 0, 0, ratio, 0, 0);
		context.clearRect(0, 0, canvasSize, canvasSize);
		paintSmiley(
			context,
			canvasSize / 2,
			canvasSize / 2,
			size,
			phase,
			this.hovered || this.focused || this.dragging
		);
	}
}

/** From 0 to 1 and back to 0 while [phase] is from [start] to [end]. */
function swell(phase: number, start: number, end: number): number {
	return phase < start || phase > end ? 0 : Math.sin(((phase - start) / (end - start)) * Math.PI);
}

/**
 * The logo of smileyface, as smileyface-web and smileyface-app draw it, in its units: a square of 32 from 1 to 33, its
 * corners rounded by 0.2237 of its side, the left eye open, the right one winking, the smile.
 */
const logo = {
	corner: 0.2237,
	eye: { x: 12, y: 14, radius: 2 },
	wink: [20, 14.9, 20.5, 12.3, 23.5, 12.3, 24, 14.9],
	smile: [10.5, 20.5, 14, 24.5, 20, 24.5, 23.5, 20.5],
	stroke: 2.2
} as const;

/** A square of [half] its side around [x], [y], its corners rounded as the logo's. */
function square(context: CanvasRenderingContext2D, x: number, y: number, half: number): void {
	const radius = 2 * half * logo.corner;
	context.beginPath();
	context.moveTo(x - half + radius, y - half);
	context.arcTo(x + half, y - half, x + half, y + half, radius);
	context.arcTo(x + half, y + half, x - half, y + half, radius);
	context.arcTo(x - half, y + half, x - half, y - half, radius);
	context.arcTo(x - half, y - half, x + half, y - half, radius);
	context.closePath();
}

/**
 * The logo of [side] around [x], [y], at [phase] of a round: a square that pulses out of it, three sparkles that
 * twinkle one after the other, and its open eye blinks.
 */
function paintSmiley(
	context: CanvasRenderingContext2D,
	x: number,
	y: number,
	side: number,
	phase: number,
	lifted: boolean
): void {
	const half = side / 2;

	// The pulse.
	for (const start of [0, 0.12]) {
		const t = (phase - start) / 0.5;
		if (t <= 0 || t >= 1) continue;
		const eased = 1 - (1 - t) ** 3;
		square(context, x, y, half * (1 + 0.6 * eased));
		context.strokeStyle = `rgb(255 201 60 / ${0.55 * (1 - t)})`;
		context.lineWidth = 3 * (1 - t) + 0.5;
		context.stroke();
	}

	// The square.
	context.save();
	context.shadowColor = 'rgb(0 0 0 / 0.3)';
	context.shadowBlur = lifted ? 14 : 8;
	context.shadowOffsetY = lifted ? 4 : 2;
	square(context, x, y, half);
	context.fillStyle = accent;
	context.fill();
	context.restore();

	// The face, in the units of the logo.
	const unit = side / 32;
	const at = (u: number, v: number) =>
		[x - half + (u - 1) * unit, y - half + (v - 1) * unit] as const;

	// The open eye, which closes for a moment.
	const open = 1 - 0.85 * swell(phase, 0.78, 0.84);
	context.beginPath();
	context.ellipse(
		...at(logo.eye.x, logo.eye.y),
		logo.eye.radius * unit,
		logo.eye.radius * unit * open,
		0,
		0,
		2 * Math.PI
	);
	context.fillStyle = onAccent;
	context.fill();

	// The wink and the smile.
	context.strokeStyle = onAccent;
	context.lineWidth = logo.stroke * unit;
	context.lineCap = 'round';
	for (const [u0, v0, u1, v1, u2, v2, u3, v3] of [logo.wink, logo.smile]) {
		context.beginPath();
		context.moveTo(...at(u0, v0));
		context.bezierCurveTo(...at(u1, v1), ...at(u2, v2), ...at(u3, v3));
		context.stroke();
	}

	// The sparkles around it, off its corners.
	for (const [dx, dy, length, start] of [
		[half * 1.15, -half * 1.15, half * 0.36, 0.18],
		[half * 1.4, -half * 0.25, half * 0.22, 0.3],
		[-half * 1.2, -half * 0.95, half * 0.26, 0.42]
	] as const) {
		const t = swell(phase, start, start + 0.22);
		if (t === 0) continue;
		paintSparkle(context, x + dx, y + dy, length * t, (t * Math.PI) / 6);
	}
}

/** A four-pointed star of [length] at [x], [y], turned by [angle]. */
function paintSparkle(
	context: CanvasRenderingContext2D,
	x: number,
	y: number,
	length: number,
	angle: number
): void {
	const point = (i: number) => {
		const direction = angle + (i * Math.PI) / 2 - Math.PI / 2;
		return [x + Math.cos(direction) * length, y + Math.sin(direction) * length] as const;
	};
	context.beginPath();
	context.moveTo(...point(0));
	for (let i = 1; i <= 4; i++) context.quadraticCurveTo(x, y, ...point(i));
	context.closePath();
	context.fillStyle = accent;
	context.fill();
	context.strokeStyle = onAccent;
	context.lineWidth = 1.2;
	context.lineJoin = 'round';
	context.stroke();
}

/** An arrow into the bottom right corner, the icon of the button that puts the smiley back. */
function cornerIcon(): SVGSVGElement {
	const namespace = 'http://www.w3.org/2000/svg';
	const svg = document.createElementNS(namespace, 'svg');
	for (const [key, value] of Object.entries({
		viewBox: '0 0 16 16',
		fill: 'none',
		stroke: 'currentColor',
		'stroke-width': '1.8',
		'stroke-linecap': 'round',
		'stroke-linejoin': 'round',
		'aria-hidden': 'true'
	})) {
		svg.setAttribute(key, value);
	}
	for (const d of ['M4 4L11 11', 'M11 5.5V11H5.5', 'M14 2V14H2']) {
		const path = document.createElementNS(namespace, 'path');
		path.setAttribute('d', d);
		svg.append(path);
	}
	return svg;
}
