#if os(iOS)
import Foundation
import SwiftUI

/// An account of smileyface, signed in to the feedback with `enableLogin`.
public struct SmileyfaceAccount: Sendable, Equatable, Codable {
    public var id: String
    public var email: String
    /// The name of its profile, empty when it has none.
    public var name: String
    /// Its picture of Google or Apple, when it signed up with one.
    public var avatarUrl: String?

    public init(id: String, email: String, name: String = "", avatarUrl: String? = nil) {
        self.id = id
        self.email = email
        self.name = name
        self.avatarUrl = avatarUrl
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        email = try container.decode(String.self, forKey: .email)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        let avatarUrl = try container.decodeIfPresent(String.self, forKey: .avatarUrl)
        self.avatarUrl = avatarUrl?.hasPrefix("https://") == true ? avatarUrl : nil
    }

    /// The name it shows: its name, else its email.
    var shownName: String {
        let name = name.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? email : name
    }
}

/// A signed-in account: its feedback token, which names it in the feedback of
/// this project only, until `expiresAt`, and nothing else of smileyface. The
/// token is opaque: it is sent, never read.
struct AccountSession: Sendable, Equatable, Codable {
    var token: String
    /// In ISO 8601.
    var expiresAt: String
    var account: SmileyfaceAccount

    var expiry: Date? {
        let format = ISO8601DateFormatter()
        format.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = format.date(from: expiresAt) { return date }
        format.formatOptions = [.withInternetDateTime]
        return format.date(from: expiresAt)
    }
}

/// Why signing in did not go on: no account has the email, the code is wrong
/// or old, the account is no member of the project, too many tries, or
/// anything else.
enum SignInError: Error, Sendable, Equatable {
    case noAccount, wrongCode, notMember, tooMany, failed
}

/// Signing in to the feedback with an account of smileyface, at the feedback
/// URL of the smileyface api with /code and /session after its path, its
/// query kept. It gives a feedback token of the project for 30 days, which is
/// kept in the store; nothing renews it, after 30 days the tester signs in
/// again.
struct FeedbackAccounts: Sendable {
    var url: URL?
    var session: URLSession = .shared

    /// Emails `email` the code of six digits to sign in with; nil once it
    /// went out, else why not.
    func sendCode(_ email: String) async -> SignInError? {
        guard let (status, _) = await post(codeUrl, ["email": email]) else { return .failed }
        switch status {
        case 200..<300: return nil
        case 404: return .noAccount
        case 429: return .tooMany
        default: return .failed
        }
    }

    /// Signs `email` in with `code`, which it was emailed, and keeps the
    /// feedback token.
    @MainActor
    func signIn(email: String, code: String) async -> Result<AccountSession, SignInError> {
        guard let (status, data) = await post(sessionUrl, ["email": email, "code": code]) else {
            return .failure(.failed)
        }
        switch status {
        case 200..<300:
            guard let session = try? JSONDecoder().decode(AccountSession.self, from: data) else {
                return .failure(.failed)
            }
            FeedbackStore.account = session
            return .success(session)
        case 400, 401: return .failure(.wrongCode)
        case 403: return .failure(Self.error(of: data) == "not_member" ? .notMember : .failed)
        case 429: return .failure(.tooMany)
        default: return .failure(.failed)
        }
    }

    /// The account kept while its token lasts: nil without one, or once it
    /// expired, which signs it out. It asks nothing of the api.
    @MainActor
    func current(now: Date = Date()) -> AccountSession? {
        guard let session = FeedbackStore.account else { return nil }
        if let expiry = session.expiry, expiry > now { return session }
        signOut()
        return nil
    }

    /// Forgets the account signed in and its token.
    @MainActor
    func signOut() {
        FeedbackStore.account = nil
    }

    /// Where the code is emailed: the feedback URL with /code after its path,
    /// its query kept; nil without one.
    var codeUrl: URL? { appending("code") }

    /// Where the code signs in: the feedback URL with /session after its
    /// path, its query kept; nil without one.
    var sessionUrl: URL? { appending("session") }

    /// The feedback URL with `step` after its path, without a slash at its
    /// end, its query kept; nil without one, or with no scheme or host.
    private func appending(_ step: String) -> URL? {
        guard let url, url.scheme != nil, url.host()?.isEmpty == false,
            var components = URLComponents(url: url, resolvingAgainstBaseURL: true)
        else { return nil }
        var path = components.percentEncodedPath
        if path.hasSuffix("/") { path.removeLast() }
        components.percentEncodedPath = "\(path)/\(step)"
        return components.url
    }

    /// The `error` of an answer of the api, e.g. not_member; nil without one.
    private static func error(of data: Data) -> String? {
        struct Answer: Decodable { var error: String }
        return (try? JSONDecoder().decode(Answer.self, from: data))?.error
    }

    private func post(_ url: URL?, _ body: [String: String]) async -> (Int, Data)? {
        guard let url else { return nil }
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(body)
        guard let (data, response) = try? await session.data(for: request),
            let status = (response as? HTTPURLResponse)?.statusCode
        else { return nil }
        return (status, data)
    }
}

/// Who sends the feedback, above the message: the account signed in, with
/// its picture and name, else Anonymous. With `enabled`, `enableLogin`, Sign
/// in opens the sign-in in its place, the email, then the code that was
/// emailed, and Sign out forgets the account; without, it stays Anonymous.
struct AccountPanel: View {
    let accounts: FeedbackAccounts
    let enabled: Bool
    let texts: SmileyfaceFeedbackTexts
    let palette: Palette

    private enum Step { case idle, email, code }

    @State private var session: AccountSession?
    @State private var step = Step.idle
    @State private var input = ""
    @State private var email = ""
    @State private var busy = false
    @State private var error: SignInError?
    @FocusState private var focused: Bool

    init(accounts: FeedbackAccounts, enabled: Bool, texts: SmileyfaceFeedbackTexts, palette: Palette) {
        self.accounts = accounts
        self.enabled = enabled
        self.texts = texts
        self.palette = palette
        _session = State(initialValue: enabled ? accounts.current() : nil)
    }

    var body: some View {
        if step == .idle {
            HStack(spacing: 10) {
                AccountAvatar(account: session?.account, palette: palette)
                Text(session?.account.shownName ?? texts.anonymous)
                    .font(Fonts.text(15, .semibold))
                    .foregroundStyle(palette.text)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if enabled {
                    Button(session == nil ? texts.signIn : texts.signOut) {
                        if session == nil { open() } else { signOut() }
                    }
                    .buttonStyle(TextButtonStyle(palette: palette))
                }
            }
            .frame(height: 36)
        } else {
            signInForm
        }
    }

    private var signInForm: some View {
        let emailStep = step == .email
        return VStack(alignment: .leading, spacing: 8) {
            Text(emailStep ? texts.signInTitle : texts.codeSent)
                .font(Fonts.text(14, .semibold))
                .foregroundStyle(palette.text)
            TextField(
                "", text: $input,
                prompt: Text(emailStep ? texts.email : texts.code).foregroundStyle(palette.muted)
            )
            .textFieldStyle(.plain)
            .font(Fonts.text(16))
            .foregroundStyle(palette.text)
            .textContentType(emailStep ? .emailAddress : .oneTimeCode)
            .keyboardType(emailStep ? .emailAddress : .numberPad)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .focused($focused)
            .disabled(busy)
            .onSubmit(submit)
            .onChange(of: input) { _, value in
                if !emailStep { input = String(value.filter(\.isNumber).prefix(6)) }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(palette.background)
                    .stroke(focused ? palette.accent : palette.line)
            }
            .accessibilityLabel(emailStep ? texts.email : texts.code)
            if let message {
                Text(message)
                    .font(Fonts.text(13, .medium))
                    .foregroundStyle(palette.error)
            }
            HStack(spacing: 4) {
                Spacer()
                Button(texts.cancel, action: close)
                    .buttonStyle(TextButtonStyle(palette: palette))
                    .disabled(busy)
                Button(emailStep ? texts.sendCode : texts.signIn, action: submit)
                    .buttonStyle(GoButtonStyle(palette: palette))
                    .disabled(busy || !valid)
            }
        }
        .onAppear { focused = true }
    }

    private var message: String? {
        switch error {
        case .noAccount: texts.noAccount
        case .wrongCode: texts.wrongCode
        case .notMember: texts.notMember
        case .tooMany: texts.tooMany
        case .failed: texts.signInFailed
        case nil: nil
        }
    }

    private var valid: Bool {
        let value = input.trimmingCharacters(in: .whitespaces)
        switch step {
        case .email: return value.wholeMatch(of: /[^@\s]+@[^@\s]+\.[^@\s]+/) != nil
        case .code: return value.wholeMatch(of: /\d{6}/) != nil
        case .idle: return false
        }
    }

    private func open() {
        step = .email
        error = nil
        input = email
    }

    private func close() {
        step = .idle
        error = nil
    }

    private func signOut() {
        accounts.signOut()
        session = nil
    }

    private func submit() {
        guard !busy, valid else { return }
        busy = true
        error = nil
        let value = input.trimmingCharacters(in: .whitespaces)
        Task { @MainActor in
            defer { busy = false }
            if step == .email {
                email = value
                error = await accounts.sendCode(value)
                if error == nil {
                    step = .code
                    input = ""
                    focused = true
                }
                return
            }
            switch await accounts.signIn(email: email, code: value) {
            case .success(let signedIn):
                session = signedIn
                step = .idle
            case .failure(let failure):
                error = failure
            }
        }
    }
}

/// The picture of `account`, else its initials on yellow; a person for
/// Anonymous.
struct AccountAvatar: View {
    let account: SmileyfaceAccount?
    let palette: Palette

    var body: some View {
        ZStack {
            Circle().fill(account == nil ? palette.line : palette.accent)
            if let account {
                Text(initials(of: account.shownName))
                    .font(Fonts.text(12, .bold))
                    .foregroundStyle(palette.onAccent)
                if let url = account.avatarUrl.flatMap(URL.init(string:)) {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image { image.resizable().scaledToFill() }
                    }
                }
            } else {
                Image(systemName: "person")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(palette.muted)
            }
        }
        .frame(width: 28, height: 28)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

/// Up to two letters of `name`, for an account without a picture.
func initials(of name: String) -> String {
    let words = name.split(whereSeparator: { " @._-".contains($0) || $0.isWhitespace }).prefix(2)
    let letters = words.compactMap { $0.first.map { String($0).uppercased() } }.joined()
    return letters.isEmpty ? "?" : letters
}

/// Sends the code or signs in: a pill in ink, faded while it can't be pressed.
struct GoButtonStyle: ButtonStyle {
    let palette: Palette
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Fonts.text(14, .semibold))
            .foregroundStyle(palette.background)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Capsule().fill(palette.text.opacity(configuration.isPressed ? 0.8 : 1)))
            .opacity(enabled ? 1 : 0.45)
            .contentShape(Capsule())
    }
}
#endif
