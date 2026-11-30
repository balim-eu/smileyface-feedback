#if os(iOS)
import Foundation

/// What the feedback keeps for the app in its user defaults: whether the intro is to show.
@MainActor
enum FeedbackStore {
    private static let introHidden = "smileyface-feedback.intro-hidden"

    /// Where it keeps it, the app's user defaults unless a test says else.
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

    /// The intro as if the app just started, for tests.
    static func resetLaunch() { introShown = false }
}
#endif
