#if os(macOS)
import Foundation

/// What the feedback keeps for the app in its user defaults: where the tester put the smiley, whether the intro is
/// to show and the account signed in.
@MainActor
enum FeedbackStore {
    private static let x = "smileyface-feedback.position.x"
    private static let y = "smileyface-feedback.position.y"
    private static let introHidden = "smileyface-feedback.intro-hidden"
    private static let accountKey = "smileyface-feedback.feedback-token"
    /// Where a build of 0.4.0 before the feedback token kept a whole session of
    /// smileyface, which goes as soon as the account is read.
    private static let formerAccountKey = "smileyface-feedback.account"

    /// Where it keeps them, the app's user defaults unless a test says else.
    static var defaults = UserDefaults.standard

    /// Whether the intro showed since the app started: it shows as the app opens, not again with every window.
    private static var introShown = false

    /// Where the tester put the smiley, from 0 to 1 of the room it has, the corner unless they moved it.
    static var position: CGPoint {
        get {
            guard let x = defaults.object(forKey: x) as? Double, let y = defaults.object(forKey: y) as? Double,
                (0...1).contains(x), (0...1).contains(y)
            else { return SmileyPlace.corner }
            return CGPoint(x: x, y: y)
        }
        set {
            if newValue == SmileyPlace.corner {
                defaults.removeObject(forKey: x)
                defaults.removeObject(forKey: y)
            } else {
                defaults.set(Double(newValue.x), forKey: x)
                defaults.set(Double(newValue.y), forKey: y)
            }
        }
    }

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
