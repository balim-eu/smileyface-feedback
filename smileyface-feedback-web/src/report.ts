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
export function reportFields(report: FeedbackReport): [string, string][] {
	const { user } = report;
	return [
		['message', report.message],
		['appVersion', report.appVersion],
		['buildNumber', report.buildNumber],
		['stage', report.stage],
		['platform', report.platform],
		['osVersion', report.osVersion],
		['locale', report.locale],
		['route', report.route],
		...(user?.id == null ? [] : [['userId', user.id] as [string, string]]),
		...(user?.email == null ? [] : [['email', user.email] as [string, string]]),
		['sentAt', report.sentAt.toISOString()]
	];
}

/**
 * Posts [report] and [screenshot], a PNG, to [url] as multipart/form-data, with the feedback [token] of the account
 * signed in as its bearer; whether it was sent: a 2xx, which a redirect is not. Without a url it is not sent: fetch would post it
 * to the page.
 */
export async function sendFeedback(
	url: string | URL,
	report: FeedbackReport,
	screenshot: Blob,
	token?: string | null
): Promise<boolean> {
	if (String(url) === '') return false;
	const form = new FormData();
	for (const [name, value] of reportFields(report)) form.append(name, value);
	form.append('screenshot', screenshot, 'screenshot.png');
	try {
		const response = await fetch(url, {
			method: 'POST',
			headers: token ? { authorization: `Bearer ${token}` } : {},
			body: form,
			credentials: 'omit',
			redirect: 'manual'
		});
		return response.ok;
	} catch {
		return false;
	}
}
