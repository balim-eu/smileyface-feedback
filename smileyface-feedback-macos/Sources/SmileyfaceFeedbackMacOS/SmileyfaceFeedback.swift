#if os(macOS)
import SwiftUI

extension View {
    /// Lets testers send feedback on what the window shows.
    ///
    /// A smiley is always over the window, pulsing and twinkling now and then;
    /// the tester drags it anywhere in the window, and a click zooms a
    /// screenshot of the window into a dialog in its middle. The tester draws
    /// on the screenshot, writes or dictates what should be different and
    /// sends both to [url] as multipart/form-data. Where the tester puts the
    /// smiley stays for the next time; away from its corner, a button beside
    /// it puts it back. Put it on the root view of the window.
    ///
    /// - Parameters:
    ///   - url: Where the feedback is posted. Without one, nil, the feedback
    ///     is there all the same, and sending it fails.
    ///   - stage: The stage of the app, e.g. staging.
    ///   - route: Where in the app the tester is, if the app tells.
    ///   - user: The signed-in user, if any.
    ///   - texts: What the feedback says: the texts built in for the app's
    ///     language, its `locale`, English, German or Turkish, unless given.
    ///   - intro: Whether the intro shows beside the smiley as the app
    ///     opens, once each time it starts, until the tester ticks "Don't
    ///     show again".
    ///   - enableLogin: Whether testers sign in with their account of
    ///     smileyface, by a code that the smileyface api of the url's origin
    ///     emails: the dialog shows who sends the feedback, Sign in and Sign
    ///     out, and the feedback goes with the account's access token.
    ///     Without, it shows Anonymous.
    public func smileyfaceFeedback(
        url: URL?,
        stage: String = "staging",
        route: (@MainActor () -> String?)? = nil,
        user: (@MainActor () -> SmileyfaceFeedbackUser?)? = nil,
        texts: SmileyfaceFeedbackTexts? = nil,
        intro: Bool = true,
        enableLogin: Bool = false
    ) -> some View {
        modifier(
            FeedbackHost(
                url: url, stage: stage, route: route, user: user, texts: texts, intro: intro,
                enableLogin: enableLogin))
    }
}

/// The smiley over the content, and the dialog once it is clicked.
struct FeedbackHost: ViewModifier {
    let url: URL?
    let stage: String
    let route: (@MainActor () -> String?)?
    let user: (@MainActor () -> SmileyfaceFeedbackUser?)?
    let texts: SmileyfaceFeedbackTexts?
    let intro: Bool
    let enableLogin: Bool

    @Environment(\.colorScheme) private var scheme
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var window = WindowHolder()
    @State private var place = SmileyPlace()
    @State private var hidden = false
    @State private var session: FeedbackSession?
    @State private var shown = false
    @State private var showsIntro = false
    @State private var dontShowAgain = false
    @Namespace private var zoom

    /// The language of the app's UI, e.g. de: its locale.
    private var language: String { locale.language.languageCode?.identifier ?? "en" }

    /// What the feedback says: the app's texts, else the ones of its language.
    private var shownTexts: SmileyfaceFeedbackTexts { texts ?? .forLanguage(language) }

    func body(content: Content) -> some View {
        let palette = Palette.of(scheme)
        let texts = shownTexts
        content
            .background(WindowReader(holder: window))
            .overlay {
                GeometryReader { proxy in
                    ZStack {
                        if let session {
                            FeedbackDialog(
                                session: session, texts: texts, palette: palette, window: proxy.size,
                                shown: shown, zoom: zoom,
                                accounts: FeedbackAccounts(url: url), enableLogin: enableLogin,
                                onClose: close, onSend: { send(session) })
                        } else if !hidden {
                            SmileyLayer(
                                place: $place, size: proxy.size, palette: palette, texts: texts, onOpen: open)
                        }
                        if showsIntro {
                            IntroLayer(
                                texts: texts, palette: palette, dontShowAgain: $dontShowAgain, onClose: closeIntro
                            )
                            .transition(.opacity)
                        }
                    }
                    .coordinateSpace(.named(SmileyLayer.space))
                }
            }
            .onAppear {
                place = SmileyPlace(at: FeedbackStore.position)
                if intro && FeedbackStore.introDue {
                    FeedbackStore.markIntroShown()
                    withAnimation(animation) { showsIntro = true }
                }
            }
    }

    /// Takes the intro away, for good when "Don't show again" is ticked.
    private func closeIntro() {
        guard showsIntro else { return }
        if dontShowAgain { FeedbackStore.hideIntro() }
        withAnimation(animation) { showsIntro = false }
    }

    private var animation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.35)
    }

    private func open() {
        closeIntro()
        Task { @MainActor in
            guard session == nil, let window = window.window else { return }
            // Out of the screenshot, a frame for the window to draw itself without.
            hidden = true
            try? await Task.sleep(for: .milliseconds(50))
            defer { hidden = false }
            guard let screenshot = capture(window) else { return }
            let report = (stage: stage, route: route?() ?? "", user: user?(), language: language)
            let sender = FeedbackSender(url: url)
            let accounts = enableLogin ? FeedbackAccounts(url: url) : nil
            session = FeedbackSession(screenshot: screenshot) { message, png in
                // The account signed in sends it, else the app's user.
                let account = accounts?.current()
                let user =
                    account.map { SmileyfaceFeedbackUser(id: $0.account.id, email: $0.account.email) } ?? report.user
                return await sender.send(
                    .now(
                        message: message, stage: report.stage, route: report.route, user: user,
                        language: report.language),
                    screenshot: png, token: account?.token)
            }
            try? await Task.sleep(for: .milliseconds(16))
            withAnimation(animation) { shown = true }
        }
    }

    private func close() {
        session?.dictation.stop()
        withAnimation(animation) {
            shown = false
        } completion: {
            session = nil
        }
    }

    private func send(_ session: FeedbackSession) {
        Task { @MainActor in
            if await session.send() { close() }
        }
    }
}
#endif
