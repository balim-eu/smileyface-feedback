/** The inks to draw on the screenshot with, the first by default. */
export const inks = ['#EF4444', '#FFC93C', '#3B82F6', '#FFFFFF', '#141414'] as const;

/** A line on the screenshot, each point from 0 to 1 of its width and height. */
export interface Stroke {
	color: string;
	points: [number, number][];
}

/** The lines drawn on the screenshot. */
export class Drawing {
	readonly strokes: Stroke[] = [];

	get isEmpty(): boolean {
		return this.strokes.length === 0;
	}

	start(x: number, y: number, color: string): void {
		this.strokes.push({ color, points: [[x, y]] });
	}

	extend(x: number, y: number): void {
		this.strokes.at(-1)?.points.push([x, y]);
	}

	undo(): void {
		this.strokes.pop();
	}
}

/**
 * Draws [strokes] over [width] × [height] pixels of [context]: round lines as wide as 1.6 % of the shorter side,
 * smoothed through the middles of their points, a dot for a single point.
 */
export function paintStrokes(
	context: CanvasRenderingContext2D,
	strokes: readonly Stroke[],
	width: number,
	height: number
): void {
	const lineWidth = Math.min(width, height) * 0.016;
	context.lineWidth = lineWidth;
	context.lineCap = 'round';
	context.lineJoin = 'round';
	for (const stroke of strokes) {
		const points = stroke.points.map(([x, y]) => [x * width, y * height] as const);
		const [first] = points;
		const last = points.at(-1);
		if (!first || !last) continue;
		context.strokeStyle = stroke.color;
		context.fillStyle = stroke.color;
		context.beginPath();
		if (points.length === 1) {
			context.arc(first[0], first[1], lineWidth / 2, 0, 2 * Math.PI);
			context.fill();
			continue;
		}
		context.moveTo(first[0], first[1]);
		for (let i = 1; i < points.length - 1; i++) {
			const [x, y] = points[i]!;
			const [nextX, nextY] = points[i + 1]!;
			context.quadraticCurveTo(x, y, (x + nextX) / 2, (y + nextY) / 2);
		}
		context.lineTo(last[0], last[1]);
		context.stroke();
	}
}

/** [screenshot] with [strokes] on it, as a PNG in its resolution. */
export function renderPng(screenshot: ImageBitmap, strokes: readonly Stroke[]): Promise<Blob> {
	const canvas = document.createElement('canvas');
	canvas.width = screenshot.width;
	canvas.height = screenshot.height;
	const context = canvas.getContext('2d');
	if (!context) return Promise.reject(new Error('There is no 2D canvas.'));
	context.drawImage(screenshot, 0, 0);
	paintStrokes(context, strokes, canvas.width, canvas.height);
	return new Promise((resolve, reject) =>
		canvas.toBlob(
			(png) => (png ? resolve(png) : reject(new Error('The screenshot could not be encoded.'))),
			'image/png'
		)
	);
}
