/** Where the smiley is, from 0 to 1 of the room it has in the window. */
export interface Position {
    x: number;
    y: number;
}
/** The bottom right corner of the window, where the smiley starts. */
export declare const corner: Position;
/** Where the tester put the smiley, the corner unless they moved it. */
export declare function readPosition(): Position;
/** Keeps where the tester put the smiley; the corner forgets it. */
export declare function writePosition(position: Position): void;
export declare function isCorner({ x, y }: Position): boolean;
/**
 * Whether the intro is to show as the page opens: until the tester ticks "Don't show again", once a session of the
 * tab, so that the pages of a site don't show it one after the other.
 */
export declare function introDue(): boolean;
/** The intro showed in this session of the tab. */
export declare function markIntroShown(): void;
/** The tester ticked "Don't show again". */
export declare function hideIntro(): void;
