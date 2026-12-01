import { AccountPanel, currentSession } from './account';
import { captureWindow, toBitmap, type Screenshot } from './capture';
import { FeedbackDialog } from './dialog';
import styles from './feedback.css?inline';
import { loadFonts } from './fonts';
import { Intro } from './intro';
import { sendFeedback, type SmileyfaceFeedbackUser } from './report';
import { Smiley } from './smiley';
import { hideIntro, introDue, markIntroShown } from './store';
import { textsForLanguage, type SmileyfaceFeedbackTexts } from './texts';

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
export function attachFeedback(options: SmileyfaceFeedbackOptions): SmileyfaceFeedback {
	let current = options;
	const locale = (): string =>
		valueOf(current.locale) || document.documentElement.lang || navigator.language || 'en';
	const texts = (): SmileyfaceFeedbackTexts => ({
		...textsForLanguage(locale()),
		...current.texts
	});

	// The smiley and the dialog live in a shadow root of their own: the page's styles stay out, theirs stay in.
	const host = document.createElement('smileyface-feedback');
	host.setAttribute(
		'style',
		'display:block;position:fixed;inset:0;z-index:2147483647;pointer-events:none;'
	);
	const root = host.attachShadow({ mode: 'open' });
	if ('adoptedStyleSheets' in root && 'replaceSync' in CSSStyleSheet.prototype) {
		const sheet = new CSSStyleSheet();
		sheet.replaceSync(styles);
		root.adoptedStyleSheets = [sheet];
	} else {
		// Safari before 16.4.
		const style = document.createElement('style');
		style.textContent = styles;
		root.append(style);
	}
	document.body.append(host);
	void loadFonts();

	let dialog: FeedbackDialog | null = null;
	let opening = false;
	let attached = true;
	const smiley = new Smiley(root, texts(), () => void open());
	let intro: Intro | null = null;
	if (options.intro !== false && introDue()) {
		markIntroShown();
		intro = new Intro(root, texts(), (dontShowAgain) => {
			if (dontShowAgain) hideIntro();
			intro = null;
		});
	}

	// The page or the browser changes its language: the smiley and the intro take it on.
	const retext = () => {
		smiley.setTexts(texts());
		intro?.setTexts(texts());
	};
	const langs = new MutationObserver(retext);
	langs.observe(document.documentElement, { attributes: true, attributeFilter: ['lang'] });
	window.addEventListener('languagechange', retext);

	async function open(): Promise<void> {
		if (opening || dialog || !attached) return;
		opening = true;
		intro?.close();
		smiley.hide();
		try {
			// The screenshot without the smiley: after a frame painted without it, for a capture of the app's own.
			await new Promise(requestAnimationFrame);
			await new Promise(requestAnimationFrame);
			const route = valueOf(current.route) ?? window.location.pathname;
			const user = valueOf(current.user);
			const language = locale();
			const screenshot = current.capture
				? await toBitmap(await current.capture())
				: await captureWindow(host);
			if (!attached) {
				screenshot.close();
				return;
			}
			// The page may make room for the dialog, e.g. the popup of an extension: smileyface-feedback[open].
			host.toggleAttribute('open', true);
			const loginEnabled = current.enableLogin === true;
			const account = new AccountPanel(texts(), current.url, loginEnabled, () =>
				requestAnimationFrame(() => dialog?.relayout())
			);
			dialog = new FeedbackDialog({
				root,
				screenshot,
				origin: () => ({ left: 0, top: 0, width: window.innerWidth, height: window.innerHeight }),
				texts: texts(),
				account: account.element,
				lang: language,
				send: async (message, png) => {
					// The account signed in sends it, else the app's user.
					const session = loginEnabled ? currentSession() : null;
					return sendFeedback(
						current.url,
						{
							message,
							appVersion: current.appVersion ?? '',
							buildNumber: current.buildNumber ?? '',
							stage: current.stage ?? 'staging',
							platform: current.platform ?? 'web',
							osVersion: current.osVersion ?? '',
							locale: language.split(/[-_]/)[0]!.toLowerCase(),
							route,
							user: session ? { id: session.account.id, email: session.account.email } : user,
							sentAt: new Date()
						},
						png,
						session?.token
					);
				},
				onClosed: () => {
					dialog = null;
					host.toggleAttribute('open', false);
					if (!attached) return;
					smiley.show();
					smiley.focus();
				}
			});
		} catch (error) {
			console.warn('smileyface-feedback: the screenshot could not be taken.', error);
			if (attached) smiley.show();
		} finally {
			opening = false;
		}
	}

	return {
		open,
		update(changes) {
			current = { ...current, ...changes };
			retext();
		},
		detach() {
			if (!attached) return;
			attached = false;
			langs.disconnect();
			window.removeEventListener('languagechange', retext);
			intro?.close();
			dialog?.dispose();
			smiley.destroy();
			host.remove();
		}
	};
}

function valueOf<T>(value: Current<T> | undefined): T | undefined {
	return typeof value === 'function' ? (value as () => T)() : value;
}
