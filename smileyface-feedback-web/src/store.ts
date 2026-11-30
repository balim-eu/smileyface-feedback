// What the feedback keeps in the browser, for the page's origin: where the tester put the smiley and whether the intro
// is to show. Every read and write may fail, e.g. without storage in a private window: then nothing is kept, and the
// smiley starts in its corner and the intro shows as if for the first time.

/** Where the smiley is, from 0 to 1 of the room it has in the window. */
export interface Position {
	x: number;
	y: number;
}

/** The bottom right corner of the window, where the smiley starts. */
export const corner: Position = { x: 1, y: 1 };

const keys = {
	position: 'smileyface-feedback:position',
	introHidden: 'smileyface-feedback:intro-hidden',
	introShown: 'smileyface-feedback:intro-shown'
} as const;

/** Where the tester put the smiley, the corner unless they moved it. */
export function readPosition(): Position {
	try {
		const value: unknown = JSON.parse(localStorage.getItem(keys.position) ?? 'null');
		if (isPosition(value)) return value;
	} catch {
		// Nothing kept, or nothing to keep it in.
	}
	return corner;
}

/** Keeps where the tester put the smiley; the corner forgets it. */
export function writePosition(position: Position): void {
	try {
		if (isCorner(position)) localStorage.removeItem(keys.position);
		else localStorage.setItem(keys.position, JSON.stringify(position));
	} catch {
		// It starts in the corner next time.
	}
}

export function isCorner({ x, y }: Position): boolean {
	return x === corner.x && y === corner.y;
}

/**
 * Whether the intro is to show as the page opens: until the tester ticks "Don't show again", once a session of the
 * tab, so that the pages of a site don't show it one after the other.
 */
export function introDue(): boolean {
	try {
		return (
			localStorage.getItem(keys.introHidden) === null &&
			sessionStorage.getItem(keys.introShown) === null
		);
	} catch {
		return true;
	}
}

/** The intro showed in this session of the tab. */
export function markIntroShown(): void {
	try {
		sessionStorage.setItem(keys.introShown, '1');
	} catch {
		// It shows again on the next page.
	}
}

/** The tester ticked "Don't show again". */
export function hideIntro(): void {
	try {
		localStorage.setItem(keys.introHidden, '1');
	} catch {
		// It shows again in the next session.
	}
}

function isPosition(value: unknown): value is Position {
	if (typeof value !== 'object' || value === null) return false;
	const { x, y } = value as Record<string, unknown>;
	return [x, y].every((n) => typeof n === 'number' && n >= 0 && n <= 1);
}
