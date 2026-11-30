import type { SmileyfaceFeedbackTexts } from './texts';

/**
 * The intro as the page opens, a dialog in the middle of the window over the dimmed page: what the smiley does, a
 * checkbox that keeps the intro away from then on, and Got it. Got it, Escape, a click beside it and the feedback
 * opening take it away.
 */
export class Intro {
	private readonly layer = document.createElement('div');
	private readonly card = document.createElement('section');
	private readonly title = document.createElement('h2');
	private readonly body = document.createElement('p');
	private readonly checkbox = document.createElement('input');
	private readonly checkLabel = document.createElement('span');
	private readonly gotIt = document.createElement('button');
	private closed = false;

	constructor(
		root: ShadowRoot,
		texts: SmileyfaceFeedbackTexts,
		/** The intro went; whether the tester ticked "Don't show again". */
		private readonly onClosed: (dontShowAgain: boolean) => void
	) {
		this.layer.className = 'intro-layer';
		this.card.className = 'intro';
		this.card.setAttribute('role', 'dialog');
		this.card.setAttribute('aria-modal', 'true');
		this.card.setAttribute('aria-labelledby', 'intro-title');
		this.card.setAttribute('aria-describedby', 'intro-body');
		this.title.id = 'intro-title';
		this.title.className = 'intro-title';
		this.body.id = 'intro-body';
		this.body.className = 'intro-body';
		const text = document.createElement('div');
		text.className = 'intro-text';
		text.append(this.title, this.body);
		const head = document.createElement('div');
		head.className = 'intro-head';
		head.append(smileyPicture(), text);
		this.checkbox.type = 'checkbox';
		const check = document.createElement('label');
		check.className = 'check';
		check.append(this.checkbox, this.checkLabel);
		this.gotIt.type = 'button';
		this.gotIt.className = 'got-it';
		const footer = document.createElement('div');
		footer.className = 'intro-footer';
		footer.append(check, this.gotIt);
		this.card.append(head, footer);
		this.layer.append(this.card);
		this.setTexts(texts);

		this.gotIt.addEventListener('click', () => this.close());
		// A click beside the intro, on the dimmed page.
		this.layer.addEventListener('click', (event) => {
			if (event.target === this.layer) this.close();
		});
		this.layer.addEventListener('keydown', (event) => {
			if (event.key === 'Escape') this.close();
		});
		root.append(this.layer);
		requestAnimationFrame(() => this.layer.classList.add('shown'));
		this.gotIt.focus({ preventScroll: true });
	}

	setTexts(texts: SmileyfaceFeedbackTexts): void {
		this.title.textContent = texts.smileyTitle;
		this.body.textContent = texts.smileyBody;
		this.checkLabel.textContent = texts.dontShowAgain;
		this.gotIt.textContent = texts.gotIt;
	}

	/** Takes the intro away and says whether the tester ticked "Don't show again". */
	close(): void {
		if (this.closed) return;
		this.closed = true;
		this.layer.remove();
		this.onClosed(this.checkbox.checked);
	}
}

/** The smiley as it is over the page, the picture of the intro. */
function smileyPicture(): SVGSVGElement {
	const namespace = 'http://www.w3.org/2000/svg';
	const svg = document.createElementNS(namespace, 'svg');
	svg.setAttribute('class', 'intro-smiley');
	svg.setAttribute('viewBox', '0 0 48 48');
	svg.setAttribute('aria-hidden', 'true');
	const shapes: [string, Record<string, string>][] = [
		[
			'circle',
			{ cx: '24', cy: '24', r: '22', fill: '#FFC93C', stroke: '#141414', 'stroke-width': '2' }
		],
		['ellipse', { cx: '16.3', cy: '19.2', rx: '2.2', ry: '3.6', fill: '#141414' }],
		['ellipse', { cx: '31.7', cy: '19.2', rx: '2.2', ry: '3.6', fill: '#141414' }],
		[
			'path',
			{
				d: 'M34.1 30.1A12.5 12.5 0 0 1 13.9 30.1',
				fill: 'none',
				stroke: '#141414',
				'stroke-width': '2.9',
				'stroke-linecap': 'round'
			}
		]
	];
	for (const [name, attributes] of shapes) {
		const shape = document.createElementNS(namespace, name);
		for (const [key, value] of Object.entries(attributes)) shape.setAttribute(key, value);
		svg.append(shape);
	}
	return svg;
}
