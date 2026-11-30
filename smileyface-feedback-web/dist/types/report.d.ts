/** The signed-in user the feedback names. */
export interface SmileyfaceFeedbackUser {
    id?: string | null;
    email?: string | null;
}
/** What the feedback tells besides the screenshot. */
export interface FeedbackReport {
    message: string;
    appVersion: string;
    buildNumber: string;
    stage: string;
    platform: string;
    osVersion: string;
    /** The language, e.g. en. */
    locale: string;
    route: string;
    user: SmileyfaceFeedbackUser | null | undefined;
    sentAt: Date;
}
/** The fields of [report] in the order of every package of smileyface-feedback, the user's only with a user. */
export declare function reportFields(report: FeedbackReport): [string, string][];
/**
 * Posts [report] and [screenshot], a PNG, to [url] as multipart/form-data, with the feedback [token] of the account
 * signed in as its bearer; whether it was sent: a 2xx, which a redirect is not. Without a url it is not sent: fetch would post it
 * to the page.
 */
export declare function sendFeedback(url: string | URL, report: FeedbackReport, screenshot: Blob, token?: string | null): Promise<boolean>;
