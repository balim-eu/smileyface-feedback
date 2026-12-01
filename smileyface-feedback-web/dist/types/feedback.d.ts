import { type Screenshot } from './capture';
import { type SmileyfaceFeedbackUser } from './report';
import { type SmileyfaceFeedbackTexts } from './texts';
/** A value, or a function that gives it when the tester opens the feedback. */
export type Current<T> = T | (() => T);
export interface SmileyfaceFeedbackOptions {
    /** Where the feedback is posted. Without one, an empty string, the feedback is there all the same, and sending fails. */
    url: string | URL;
    /** The stage of the app, staging unless given. */
    stage?: string;
    /** The version of the app, empty unless given. */
    appVersion?: string;
    /** The build of the app, empty unless given. */
    buildNumber?: string;
    /** Where in the app the tester is: the path of the page unless given. */
    route?: Current<string>;
    /** The signed-in user, none unless given. */
    user?: Current<SmileyfaceFeedbackUser | null | undefined>;
    /** The language of the app: the lang of <html> unless given, else the browser's. */
    locale?: Current<string>;
    /** The platform: web unless given, e.g. macos in a desktop app. */
    platform?: string;
    /** The version of the operating system, empty unless given, e.g. by a desktop app. */
    osVersion?: string;
    /**
     * What the feedback says: the texts built in for the language of [locale], English, German or Turkish, and over
     * them what is given.
     */
    texts?: Partial<SmileyfaceFeedbackTexts>;
    /**
     * Whether the intro shows as the page opens, a dialog in the middle of the window, once a session of the tab until
     * the tester ticks "Don't show again": unless false.
     */
    intro?: boolean;
    /**
     * Whether testers sign in with their account of smileyface, by a code that the smileyface api of the URL's origin
     * emails: the dialog shows who sends the feedback, Sign in and Sign out, and the feedback goes with the account's
     * access token. False unless given: it shows Anonymous.
     */
    enableLogin?: boolean;
    /**
     * Takes the screenshot of the window: the page rendered from its DOM unless given, e.g. by a desktop app with a
     * screenshot of its own.
     */
    capture?: () => Promise<Screenshot>;
}
/** The feedback on a page, from attachFeedback. */
export interface SmileyfaceFeedback {
    /** Takes the screenshot and opens the dialog, as a click on the smiley does. */
    open(): Promise<void>;
    /** Changes what [options] gives, e.g. the route of an app whose router the page's path does not show. */
    update(options: Partial<SmileyfaceFeedbackOptions>): void;
    /** Takes the smiley and the dialog off the page. */
    detach(): void;
}
/**
 * Lets testers send feedback on what the page shows: a smiley is always over it, which the tester drags anywhere in
 * the window, and a click on it takes a screenshot of the window into a dialog in its middle. The tester draws on
 * the screenshot, writes or dictates what should be different and sends both to the URL. Cancel zooms the
 * screenshot back out into the page.
 */
export declare function attachFeedback(options: SmileyfaceFeedbackOptions): SmileyfaceFeedback;
