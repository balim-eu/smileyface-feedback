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
/**
 * Where the account signs in to the feedback, the feedback URL with /code or /session after its path, its key kept:
 * the smileyface api answers there for the project of the URL alone; none without a URL.
 */
export declare function signInUrl(url: string | URL, step: 'code' | 'session'): string | null;
/** Emails [email] the code of six digits to sign in with; null once it went out, else why not. */
export declare function sendCode(url: string | URL, email: string): Promise<SignInError | null>;
/** Signs [email] in with [code], which it was emailed: the session, else why not. */
export declare function signIn(url: string | URL, email: string, code: string): Promise<AccountSession | SignInError>;
/**
 * The session kept while its token lasts: null without one, or when it ended, which signs it out. Nothing renews it,
 * the tester signs in again.
 */
export declare function currentSession(now?: number): AccountSession | null;
/**
 * The session kept in the browser, for the page's origin; none when nothing is kept or it cannot be read. A whole
 * session of smileyface that a build of 0.4.0 before the feedback token kept goes at once.
 */
export declare function readSession(): AccountSession | null;
/** Keeps [session] for the next pages, or forgets it: signs out. */
export declare function writeSession(session: AccountSession | null): void;
/** The name an account shows: its name, else its email. */
export declare function nameOf(account: SmileyfaceAccount): string;
/** Up to two letters of [name], for an account without a picture. */
export declare function initialsOf(name: string): string;
/**
 * Who sends the feedback, above the message: the account signed in, with its picture and name, else Anonymous. With
 * [enabled], `enableLogin`, Sign in opens the sign-in in its place, the email, then the code that was emailed, and
 * Sign out forgets the account; without, it stays Anonymous.
 */
export declare class AccountPanel {
    private readonly texts;
    private readonly url;
    private readonly enabled;
    /** It changed size, e.g. the sign-in opened. */
    private readonly onResize;
    readonly element: HTMLDivElement;
    private session;
    private step;
    private email;
    private busy;
    private error;
    constructor(texts: SmileyfaceFeedbackTexts, url: string | URL, enabled: boolean, 
    /** It changed size, e.g. the sign-in opened. */
    onResize: () => void);
    private render;
    private renderSignIn;
    private readonly openSignIn;
    private readonly closeSignIn;
    private readonly signOut;
    private sendCode;
    private signIn;
}
