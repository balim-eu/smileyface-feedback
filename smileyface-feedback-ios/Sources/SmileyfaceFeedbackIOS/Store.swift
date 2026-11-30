#if os(iOS)
import Foundation

/// What the feedback keeps for the app in its user defaults: whether the intro is to show and the account signed in.
@MainActor
enum FeedbackStore {
    private static let introHidden = "smileyface-feedback.intro-hidden"
    private static let accountKey = "smileyface-feedback.feedback-token"
    /// Where a build of 0.4.0 before the feedback token kept a whole session of
    /// smileyface, which goes as soon as the account is read.
    private static let formerAccountKey = "smileyface-feedback.account"

    /// Where it keeps them, the app's user defaults unless a test says else.
    static var defaults = UserDefaults.standard

    /// Whether the intro showed since the app started: it shows as the app opens, not again on every screen.
    private static var introShown = false

    /// Whether the intro is to show as the app opens: until the tester ticks "Don't show again", once each time the
    /// app starts.
    static var introDue: Bool { !introShown && !defaults.bool(forKey: introHidden) }

    /// The intro showed since the app started.
    static func markIntroShown() { introShown = true }

    /// The tester ticked "Don't show again".
    static func hideIntro() { defaults.set(true, forKey: introHidden) }

    /// The account signed in, with `enableLogin`; nil to sign it out.
    static var account: AccountSession? {
        get {
            defaults.removeObject(forKey: formerAccountKey)
            guard let data = defaults.data(forKey: accountKey) else { return nil }
            return try? JSONDecoder().decode(AccountSession.self, from: data)
        }
        set {
            if let newValue, let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: accountKey)
            } else {
                defaults.removeObject(forKey: accountKey)
            }
        }
    }

    /// The intro as if the app just started, for tests.
    static func resetLaunch() { introShown = false }
}
#endif
