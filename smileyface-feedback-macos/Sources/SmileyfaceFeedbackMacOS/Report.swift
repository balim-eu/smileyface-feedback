#if os(macOS)
import Foundation

/// The signed-in user the feedback names.
public struct SmileyfaceFeedbackUser: Sendable, Equatable {
    public var id: String?
    public var email: String?

    public init(id: String? = nil, email: String? = nil) {
        self.id = id
        self.email = email
    }
}

/// What a feedback says about the app besides the message and the screenshot.
struct FeedbackReport: Sendable, Equatable {
    var message: String
    var appVersion: String
    var buildNumber: String
    var stage: String
    var platform = "macos"
    var osVersion: String
    var locale: String
    var route: String
    var user: SmileyfaceFeedbackUser?
    var sentAt: Date

    /// The report of this app, its version and its language, as it is now.
    @MainActor
    static func now(
        message: String,
        stage: String,
        route: String,
        user: SmileyfaceFeedbackUser?
    ) -> FeedbackReport {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let language = Bundle.main.preferredLocalizations.first ?? "en"
        return FeedbackReport(
            message: message,
            appVersion: info["CFBundleShortVersionString"] as? String ?? "",
            buildNumber: info["CFBundleVersion"] as? String ?? "",
            stage: stage,
            osVersion: "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)",
            locale: Locale(identifier: language).language.languageCode?.identifier ?? language,
            route: route,
            user: user,
            sentAt: Date()
        )
    }

    /// The fields of the form, in the order they are sent; the user's only with
    /// one.
    var fields: [(name: String, value: String)] {
        var fields = [
            ("message", message),
            ("appVersion", appVersion),
            ("buildNumber", buildNumber),
            ("stage", stage),
            ("platform", platform),
            ("osVersion", osVersion),
            ("locale", locale),
            ("route", route),
        ]
        if let id = user?.id { fields.append(("userId", id)) }
        if let email = user?.email { fields.append(("email", email)) }
        let format = ISO8601DateFormatter()
        format.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        fields.append(("sentAt", format.string(from: sentAt)))
        return fields.map { (name: $0.0, value: $0.1) }
    }
}

/// Posts feedback to its URL as multipart/form-data: the fields of the report
/// and the screenshot as screenshot.png. Without a URL nothing is sent.
struct FeedbackSender: Sendable {
    var url: URL?
    var session: URLSession = .shared

    /// Whether the URL took it: any 2xx; anything else, a redirect too, is not.
    /// With the feedback `token` of the account signed in as its bearer.
    func send(_ report: FeedbackReport, screenshot: Data, token: String? = nil) async -> Bool {
        guard let url else { return false }
        let boundary = "smileyface-feedback-\(UUID().uuidString)"
        var request = URLRequest(url: url, timeoutInterval: 60)
        request.httpMethod = "POST"
        request.setValue(
            "multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let body = Self.body(fields: report.fields, screenshot: screenshot, boundary: boundary)
        do {
            let (_, response) = try await session.upload(for: request, from: body, delegate: NoRedirects())
            guard let status = (response as? HTTPURLResponse)?.statusCode else { return false }
            return (200..<300).contains(status)
        } catch {
            return false
        }
    }

    static func body(
        fields: [(name: String, value: String)], screenshot: Data, boundary: String
    ) -> Data {
        var body = Data()
        func line(_ text: String = "") { body.append(Data("\(text)\r\n".utf8)) }
        for (name, value) in fields {
            line("--\(boundary)")
            line("Content-Disposition: form-data; name=\"\(name)\"")
            line()
            line(value)
        }
        line("--\(boundary)")
        line("Content-Disposition: form-data; name=\"screenshot\"; filename=\"screenshot.png\"")
        line("Content-Type: image/png")
        line()
        body.append(screenshot)
        line()
        line("--\(boundary)--")
        return body
    }
}

/// Keeps a redirect as the answer, which is no 2xx.
private final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest
    ) async -> URLRequest? {
        nil
    }
}
#endif
