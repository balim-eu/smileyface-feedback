import type { SmileyfaceFeedbackTexts } from './texts';

/** An account of smileyface, signed in to the feedback with `enableLogin`. */
export interface SmileyfaceAccount {
	id: string;
	email: string;
	/** The name of its profile, empty when it has none. */
	name: string;
	/** Its picture of Google or Apple, when it signed up with one. */
	avatarUrl?: string | null;
}

/**
 * A signed-in account: the token of the smileyface api that names it in the feedback of this project alone, until
 * [expiresAt]. It is no session of smileyface, which never reaches the page: a script that takes it can only send
 * this project's feedback under this name.
 */
export interface AccountSession {
	token: string;
	/** In ISO 8601, 30 days after signing in: then the tester signs in again. */
	expiresAt: string;
	account: SmileyfaceAccount;
}

/**
 * Why signing in did not go on: no account has the email, the code is wrong or old, the account is none of the
 * project's, too many tries for now, or anything else.
 */
export type SignInError = 'noAccount' | 'wrongCode' | 'notMember' | 'tooMany' | 'failed';

const key = 'smileyface-feedback:feedback-token';

/** Where 0.4.0 before the feedback token kept a whole session of smileyface, which goes as soon as it is read. */
const formerKey = 'smileyface-feedback:account';

/**
 * Where the account signs in to the feedback, the feedback URL with /code or /session after its path, its key kept:
 * the smileyface api answers there for the project of the URL alone; none without a URL.
 */
export function signInUrl(url: string | URL, step: 'code' | 'session'): string | null {
	try {
		if (String(url) === '') return null;
		const address = new URL(url);
		address.pathname = `${address.pathname.replace(/\/+$/, '')}/${step}`;
		return address.href;
	} catch {
		return null;
	}
}

/** Emails [email] the code of six digits to sign in with; null once it went out, else why not. */
export async function sendCode(url: string | URL, email: string): Promise<SignInError | null> {
	const response = await post(signInUrl(url, 'code'), { email });
	if (response?.ok) return null;
	if (response?.status === 404) return 'noAccount';
	return response?.status === 429 ? 'tooMany' : 'failed';
}

/** Signs [email] in with [code], which it was emailed: the session, else why not. */
export async function signIn(
	url: string | URL,
	email: string,
	code: string
): Promise<AccountSession | SignInError> {
	const response = await post(signInUrl(url, 'session'), { email, code });
	if (response?.status === 400 || response?.status === 401) return 'wrongCode';
	if (response?.status === 429) return 'tooMany';
	if (response?.status === 403) {
		const answer: unknown = await response.json().catch(() => null);
		const error =
			typeof answer === 'object' && answer !== null ? (answer as { error?: unknown }).error : null;
		return error === 'not_member' ? 'notMember' : 'failed';
	}
	return (response?.ok && sessionOf(await response.json().catch(() => null))) || 'failed';
}

/**
 * The session kept while its token lasts: null without one, or when it ended, which signs it out. Nothing renews it,
 * the tester signs in again.
 */
export function currentSession(now = Date.now()): AccountSession | null {
	const session = readSession();
	if (session && Date.parse(session.expiresAt) > now) return session;
	if (session) writeSession(null);
	return null;
}

/**
 * The session kept in the browser, for the page's origin; none when nothing is kept or it cannot be read. A whole
 * session of smileyface that a build of 0.4.0 before the feedback token kept goes at once.
 */
export function readSession(): AccountSession | null {
	try {
		localStorage.removeItem(formerKey);
		return sessionOf(JSON.parse(localStorage.getItem(key) ?? 'null'));
	} catch {
		return null;
	}
}

/** Keeps [session] for the next pages, or forgets it: signs out. */
export function writeSession(session: AccountSession | null): void {
	try {
		if (session) localStorage.setItem(key, JSON.stringify(session));
		else localStorage.removeItem(key);
	} catch {
		// Signed in for this page only.
	}
}

/** The name an account shows: its name, else its email. */
export function nameOf(account: SmileyfaceAccount): string {
	return account.name.trim() || account.email;
}

/** Up to two letters of [name], for an account without a picture. */
export function initialsOf(name: string): string {
	const words = name
		.split(/[\s@._-]+/)
		.filter(Boolean)
		.slice(0, 2);
	return words.map((word) => [...word][0]!.toUpperCase()).join('') || '?';
}

async function post(to: string | null, body: object): Promise<Response | null> {
	if (!to) return null;
	try {
		return await fetch(to, {
			method: 'POST',
			headers: { 'content-type': 'application/json' },
			body: JSON.stringify(body),
			credentials: 'omit',
			redirect: 'manual'
		});
	} catch {
		return null;
	}
}

function sessionOf(value: unknown): AccountSession | null {
	if (typeof value !== 'object' || value === null) return null;
	const { token, expiresAt, account } = value as Record<string, unknown>;
	if (
		typeof token !== 'string' ||
		token === '' ||
		typeof expiresAt !== 'string' ||
		Number.isNaN(Date.parse(expiresAt)) ||
		typeof account !== 'object' ||
		account === null
	) {
		return null;
	}
	const { id, email, name, avatarUrl } = account as Record<string, unknown>;
	if (typeof id !== 'string' || typeof email !== 'string') return null;
	return {
		token,
		expiresAt,
		account: {
			id,
			email,
			name: typeof name === 'string' ? name : '',
			avatarUrl:
				typeof avatarUrl === 'string' && avatarUrl.startsWith('https://') ? avatarUrl : null
		}
	};
}

/**
 * Who sends the feedback, above the message: the account signed in, with its picture and name, else Anonymous. With
 * [enabled], `enableLogin`, Sign in opens the sign-in in its place, the email, then the code that was emailed, and
 * Sign out forgets the account; without, it stays Anonymous.
 */
export class AccountPanel {
	readonly element = document.createElement('div');
	private session: AccountSession | null;
	private step: 'idle' | 'email' | 'code' = 'idle';
	private email = '';
	private busy = false;
	private error: SignInError | null = null;

	constructor(
		private readonly texts: SmileyfaceFeedbackTexts,
		private readonly url: string | URL,
		private readonly enabled: boolean,
		/** It changed size, e.g. the sign-in opened. */
		private readonly onResize: () => void
	) {
		this.element.className = 'account';
		this.session = enabled ? currentSession() : null;
		this.render();
	}

	private render(): void {
		const { texts } = this;
		if (this.step === 'idle') {
			const account = this.session?.account;
			const name = account ? nameOf(account) : texts.anonymous;
			const label = element('span', 'account-name', name);
			const parts: Node[] = [avatar(account ?? null), label];
			if (this.enabled) {
				const action = button('text-button account-action', account ? texts.signOut : texts.signIn);
				action.addEventListener('click', account ? this.signOut : this.openSignIn);
				parts.push(action);
			}
			this.element.replaceChildren(element('div', 'account-row', ...parts));
		} else {
			this.renderSignIn();
		}
		this.onResize();
	}

	private renderSignIn(): void {
		const { texts } = this;
		const emailStep = this.step === 'email';
		const input = document.createElement('input');
		input.className = 'account-input';
		if (emailStep) {
			input.type = 'email';
			input.autocomplete = 'email';
			input.value = this.email;
			input.placeholder = texts.email;
			input.setAttribute('aria-label', texts.email);
		} else {
			input.inputMode = 'numeric';
			input.autocomplete = 'one-time-code';
			input.maxLength = 6;
			input.placeholder = texts.code;
			input.setAttribute('aria-label', texts.code);
		}
		input.disabled = this.busy;
		const error = element(
			'p',
			'note error',
			this.error === null
				? ''
				: {
						noAccount: texts.noAccount,
						wrongCode: texts.wrongCode,
						notMember: texts.notMember,
						tooMany: texts.tooMany,
						failed: texts.signInFailed
					}[this.error]
		);
		error.hidden = this.error === null;
		error.setAttribute('aria-live', 'polite');
		const cancel = button('text-button', texts.cancel);
		cancel.disabled = this.busy;
		cancel.addEventListener('click', this.closeSignIn);
		const go = button('account-go', emailStep ? texts.sendCode : texts.signIn);
		const update = () => {
			go.disabled =
				this.busy ||
				(emailStep
					? !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(input.value.trim())
					: !/^\d{6}$/.test(input.value.trim()));
		};
		update();
		input.addEventListener('input', update);
		const submit = () => {
			if (go.disabled) return;
			void (emailStep ? this.sendCode(input.value) : this.signIn(input.value));
		};
		go.addEventListener('click', submit);
		input.addEventListener('keydown', (event) => {
			if (event.key !== 'Enter' || event.metaKey || event.ctrlKey) return;
			event.preventDefault();
			event.stopPropagation();
			submit();
		});
		this.element.replaceChildren(
			element('p', 'account-title', emailStep ? texts.signInTitle : texts.codeSent),
			input,
			error,
			element('div', 'account-buttons', cancel, go)
		);
		if (!this.busy) queueMicrotask(() => input.focus({ preventScroll: true }));
	}

	private readonly openSignIn = (): void => {
		this.step = 'email';
		this.error = null;
		this.render();
	};

	private readonly closeSignIn = (): void => {
		this.step = 'idle';
		this.error = null;
		this.render();
	};

	private readonly signOut = (): void => {
		this.session = null;
		writeSession(null);
		this.render();
	};

	private async sendCode(email: string): Promise<void> {
		this.email = email.trim();
		this.busy = true;
		this.error = null;
		this.render();
		const error = await sendCode(this.url, this.email);
		this.busy = false;
		this.error = error;
		if (!error) this.step = 'code';
		this.render();
	}

	private async signIn(code: string): Promise<void> {
		this.busy = true;
		this.error = null;
		this.render();
		const result = await signIn(this.url, this.email, code.trim());
		this.busy = false;
		if (typeof result === 'string') {
			this.error = result;
		} else {
			this.session = result;
			writeSession(result);
			this.step = 'idle';
		}
		this.render();
	}
}

/** The picture of [account], else its initials; a person for Anonymous. */
function avatar(account: SmileyfaceAccount | null): HTMLElement {
	const holder = element('span', 'avatar');
	holder.setAttribute('aria-hidden', 'true');
	if (!account) {
		holder.classList.add('anonymous');
		const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
		svg.setAttribute('viewBox', '0 0 20 20');
		const path = document.createElementNS('http://www.w3.org/2000/svg', 'path');
		path.setAttribute(
			'd',
			'M10 10.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7ZM3.5 17.5c.8-3 3.4-4.8 6.5-4.8s5.7 1.8 6.5 4.8'
		);
		svg.append(path);
		holder.append(svg);
		return holder;
	}
	holder.textContent = initialsOf(nameOf(account));
	if (account.avatarUrl) {
		const image = document.createElement('img');
		image.alt = '';
		image.referrerPolicy = 'no-referrer';
		image.src = account.avatarUrl;
		image.addEventListener('error', () => image.remove());
		holder.append(image);
	}
	return holder;
}

function button(className: string, text: string): HTMLButtonElement {
	const node = element('button', className, text);
	node.type = 'button';
	return node;
}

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
