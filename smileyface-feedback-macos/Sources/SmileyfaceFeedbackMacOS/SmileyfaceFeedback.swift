#if os(macOS)
import SwiftUI

extension View {
    /// Lets testers send feedback on what the window shows.
    ///
    /// A smiley is always over the window, pulsing and twinkling now and then;
    /// the tester drags it anywhere in the window, and a click zooms a
    /// screenshot of the window into a dialog in its middle. The tester draws
    /// on the screenshot, writes or dictates what should be different and
    /// sends both to [url] as multipart/form-data. Put it on the root view of
    /// the window.
    ///
    /// - Parameters:
    ///   - url: Where the feedback is posted. Without one, nil, the feedback
    ///     is there all the same, and sending it fails.
    ///   - stage: The stage of the app, e.g. staging.
    ///   - route: Where in the app the tester is, if the app tells.
    ///   - user: The signed-in user, if any.
    ///   - texts: What the feedback says, English unless given.
    public func smileyfaceFeedback(
        url: URL?,
        stage: String = "staging",
        route: (@MainActor () -> String?)? = nil,
        user: (@MainActor () -> SmileyfaceFeedbackUser?)? = nil,
        texts: SmileyfaceFeedbackTexts = SmileyfaceFeedbackTexts()
    ) -> some View {
        modifier(
            FeedbackHost(url: url, stage: stage, route: route, user: user, texts: texts))
    }
}

/// The smiley over the content, and the dialog once it is clicked.
struct FeedbackHost: ViewModifier {
    let url: URL?
    let stage: String
    let route: (@MainActor () -> String?)?
    let user: (@MainActor () -> SmileyfaceFeedbackUser?)?
    let texts: SmileyfaceFeedbackTexts

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var window = WindowHolder()
    @State private var place = SmileyPlace()
    @State private var hidden = false
    @State private var session: FeedbackSession?
    @State private var shown = false
    @Namespace private var zoom

    func body(content: Content) -> some View {
        let palette = Palette.of(scheme)
        content
            .background(WindowReader(holder: window))
            .overlay {
                GeometryReader { proxy in
                    ZStack {
                        if let session {
                            FeedbackDialog(
                                session: session, texts: texts, palette: palette, window: proxy.size,
                                shown: shown, zoom: zoom, onClose: close, onSend: { send(session) })
                        } else if !hidden {
                            SmileyLayer(
                                place: $place, size: proxy.size, palette: palette, texts: texts, onOpen: open)
                        }
                    }
                    .coordinateSpace(.named(SmileyLayer.space))
                }
            }
    }

    private var animation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.35)
    }

    private func open() {
        Task { @MainActor in
            guard session == nil, let window = window.window else { return }
            // Out of the screenshot, a frame for the window to draw itself without.
            hidden = true
            try? await Task.sleep(for: .milliseconds(50))
            defer { hidden = false }
            guard let screenshot = capture(window) else { return }
            let report = (stage: stage, route: route?() ?? "", user: user?())
            let sender = FeedbackSender(url: url)
            session = FeedbackSession(screenshot: screenshot) { message, png in
                await sender.send(
                    .now(message: message, stage: report.stage, route: report.route, user: report.user),
                    screenshot: png)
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
