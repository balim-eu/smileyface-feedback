#if os(iOS)
import SwiftUI
import UIKit

extension View {
    /// Lets testers send feedback on what the app shows, from any screen.
    ///
    /// A shake of the device takes a screenshot of the screen, which shrinks
    /// into the feedback page, over everything the app shows. The tester draws
    /// on it, writes or dictates what should be different and sends both to
    /// [url] as multipart/form-data. Cancel zooms the screenshot back out. As
    /// the app opens, an intro in the middle of the screen says to shake it.
    /// Put it on the root view of the app.
    ///
    /// - Parameters:
    ///   - url: Where the feedback is posted. Without one, nil, the feedback
    ///     is there all the same, and sending it fails.
    ///   - stage: The stage of the app, e.g. staging.
    ///   - route: Where in the app the tester is, if the app tells.
    ///   - user: The signed-in user, if any.
    ///   - texts: What the feedback says: the texts built in for the app's
    ///     language, its `locale`, English, German or Turkish, unless given.
    ///   - intro: Whether the intro shows as the app opens, once each time it
    ///     starts, until the tester ticks "Don't show again".
    ///   - enableLogin: Whether testers sign in with their account of
    ///     smileyface, by a code that the smileyface api of the url's origin
    ///     emails: the page shows who sends the feedback, Sign in and Sign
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

/// Listens for shakes while the view is on the screen and shows the page; as
/// the app opens, the intro in the middle of the screen over the dimmed app.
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
    @State private var shakes = ShakeDetector()
    @State private var presenter = FeedbackPresenter()
    @State private var showsIntro = false
    @State private var dontShowAgain = false

    /// The language of the app's UI, e.g. de: its locale.
    private var language: String { locale.language.languageCode?.identifier ?? "en" }

    /// What the feedback says: the app's texts, else the ones of its language.
    private var shownTexts: SmileyfaceFeedbackTexts { texts ?? .forLanguage(language) }

    func body(content: Content) -> some View {
        content
            .background(WindowReader(holder: window))
            .overlay {
                if showsIntro {
                    ZStack {
                        Palette.of(scheme).barrier
                            .ignoresSafeArea()
                            .contentShape(Rectangle())
                            .onTapGesture(perform: closeIntro)
                            .accessibilityHidden(true)
                        ShakeIntro(
                            texts: shownTexts, palette: .of(scheme), dontShowAgain: $dontShowAgain,
                            onGotIt: closeIntro
                        )
                        .padding(16)
                    }
                    .transition(.opacity)
                }
            }
            .onAppear {
                shakes.start(onShake: open)
                if intro && FeedbackStore.introDue {
                    FeedbackStore.markIntroShown()
                    withAnimation(animation) { showsIntro = true }
                }
            }
            .onDisappear { shakes.stop() }
    }

    private var animation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.35)
    }

    /// Takes the intro away, for good when "Don't show again" is ticked.
    private func closeIntro() {
        guard showsIntro else { return }
        if dontShowAgain { FeedbackStore.hideIntro() }
        withAnimation(animation) { showsIntro = false }
    }

    private func open() {
        closeIntro()
        guard let window = window.window else { return }
        let report = (stage: stage, route: route?() ?? "", user: user?(), language: language)
        let sender = FeedbackSender(url: url)
        let accounts = FeedbackAccounts(url: url)
        let enableLogin = enableLogin
        presenter.present(over: window, texts: shownTexts, accounts: accounts, enableLogin: enableLogin) {
            message, png in
            // The account signed in sends it, else the app's user.
            let account = enableLogin ? accounts.current() : nil
            let user =
                account.map { SmileyfaceFeedbackUser(id: $0.account.id, email: $0.account.email) } ?? report.user
            return await sender.send(
                .now(
                    message: message, stage: report.stage, route: report.route, user: user,
                    language: report.language),
                screenshot: png, token: account?.token)
        }
    }
}

/// Shows the page in a window of its own over the app's, so it covers the
/// sheets and alerts of the app too.
@MainActor
final class FeedbackPresenter {
    private var window: UIWindow?

    func present(
        over app: UIWindow, texts: SmileyfaceFeedbackTexts, accounts: FeedbackAccounts, enableLogin: Bool,
        send: @escaping @MainActor (String, Data) async -> Bool
    ) {
        guard window == nil, let scene = app.windowScene, let screenshot = capture(app) else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let session = FeedbackSession(screenshot: screenshot, send: send)
        let page = FeedbackPage(
            session: session, texts: texts, accounts: accounts, enableLogin: enableLogin
        ) { [weak self, weak app] in
            self?.window?.isHidden = true
            self?.window = nil
            app?.makeKey()
        }
        let controller = UIHostingController(rootView: page)
        controller.view.backgroundColor = .clear
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert + 1
        window.backgroundColor = .clear
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
    }
}

/// The window of the view, which the feedback takes its screenshot of.
@MainActor
final class WindowHolder {
    weak var window: UIWindow?
}

/// Tells the window it is in, in the background of a view.
struct WindowReader: UIViewRepresentable {
    let holder: WindowHolder

    func makeUIView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.holder = holder
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: ReaderView, context: Context) {
        view.holder = holder
        holder.window = view.window
    }

    final class ReaderView: UIView {
        var holder: WindowHolder?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            holder?.window = window
        }
    }
}

/// What [window] shows, at most at twice the points.
@MainActor
func capture(_ window: UIWindow) -> CGImage? {
    let format = UIGraphicsImageRendererFormat()
    format.scale = min(window.screen.scale, 2)
    let renderer = UIGraphicsImageRenderer(bounds: window.bounds, format: format)
    let image = renderer.image { _ in
        _ = window.drawHierarchy(in: window.bounds, afterScreenUpdates: false)
    }
    return image.cgImage
}
#endif
