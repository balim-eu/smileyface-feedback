#if os(iOS)
import SwiftUI

/// The size of the screenshot of [ratio] in [area], as large as it fits.
func fit(_ ratio: CGFloat, in area: CGSize) -> CGSize {
    let ratio = max(ratio, 0.01)
    let width = min(area.width, area.height * ratio)
    return CGSize(width: max(0, width.rounded(.down)), height: max(0, (width / ratio).rounded(.down)))
}

enum Zoom: Hashable {
    case screen, slot
}

/// The feedback of phones and tablets, a page over the app: the screenshot
/// shrinks from the screen into it to be drawn on, under a header with
/// Cancel and Send and over the inks and the message.
struct FeedbackPage: View {
    @Bindable var session: FeedbackSession
    let texts: SmileyfaceFeedbackTexts
    let accounts: FeedbackAccounts
    let enableLogin: Bool
    let onClose: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Bool
    @FocusState private var writing: Bool
    @Namespace private var zoom

    init(
        session: FeedbackSession, texts: SmileyfaceFeedbackTexts, accounts: FeedbackAccounts = FeedbackAccounts(),
        enableLogin: Bool = false, shown: Bool = false, onClose: @escaping () -> Void
    ) {
        self.session = session
        self.texts = texts
        self.accounts = accounts
        self.enableLogin = enableLogin
        self.onClose = onClose
        _shown = State(initialValue: shown)
    }

    var body: some View {
        let palette = Palette.of(scheme)
        ZStack {
            palette.background.opacity(shown ? 1 : 0).ignoresSafeArea()
            VStack(spacing: 0) {
                header(palette)
                    .offset(y: shown ? 0 : -160)
                GeometryReader { area in
                    Color.clear
                        .frame(
                            width: fit(session.ratio, in: area.size).width,
                            height: fit(session.ratio, in: area.size).height
                        )
                        .matchedGeometryEffect(id: Zoom.slot, in: zoom, isSource: true)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(EdgeInsets(top: 4, leading: 24, bottom: 16, trailing: 24))
                footer(palette)
                    .offset(y: shown ? 0 : 480)
            }
            // Where the screenshot zooms from: the whole screen.
            Color.clear
                .ignoresSafeArea()
                .matchedGeometryEffect(id: Zoom.screen, in: zoom, isSource: true)
                .allowsHitTesting(false)
            ScreenshotCanvas(
                session: session, hint: writing ? nil : texts.hint, palette: palette, rounded: shown ? 16 : 0
            )
            .matchedGeometryEffect(id: shown ? Zoom.slot : Zoom.screen, in: zoom, isSource: false)
            .shadow(color: palette.shadow.opacity(shown ? 0.6 : 0), radius: 8, y: 4)
        }
        .font(Fonts.text(15))
        .foregroundStyle(palette.text)
        .onAppear { withAnimation(animation) { shown = true } }
    }

    private var animation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .smooth(duration: 0.35)
    }

    private func close() {
        session.dictation.stop()
        writing = false
        withAnimation(animation) {
            shown = false
        } completion: {
            onClose()
        }
    }

    private func send() {
        writing = false
        Task {
            guard await session.send() else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            close()
        }
    }

    private func header(_ palette: Palette) -> some View {
        ZStack {
            Text(texts.title).font(Fonts.heading(19))
            HStack {
                Button(texts.cancel, action: close)
                    .buttonStyle(TextButtonStyle(palette: palette))
                    .disabled(session.sending)
                Spacer()
                Button(session.sending ? texts.sending : texts.send, action: send)
                    .buttonStyle(SendButtonStyle(palette: palette))
                    .disabled(!session.canSend)
            }
        }
        .frame(height: 56)
        .padding(.horizontal, 8)
    }

    private func footer(_ palette: Palette) -> some View {
        VStack(spacing: 12) {
            if !writing {
                Tools(session: session, texts: texts, palette: palette)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            // Who sends it above the message: the account signed in, else Anonymous.
            VStack(spacing: 10) {
                AccountPanel(accounts: accounts, enabled: enableLogin, texts: texts, palette: palette)
                Composer(session: session, texts: texts, palette: palette, writing: $writing)
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous)
                    .fill(palette.surface)
                    .shadow(color: palette.shadow, radius: 10, y: -4)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .animation(.easeOut(duration: 0.25), value: writing)
    }
}

/// The screenshot to draw on, with the hint until there is a line.
struct ScreenshotCanvas: View {
    @Bindable var session: FeedbackSession
    let hint: String?
    let palette: Palette
    let rounded: CGFloat

    @State private var drawing = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack(alignment: .bottom) {
                Image(decorative: session.screenshot, scale: 1)
                    .resizable()
                Canvas { context, size in
                    for stroke in session.strokes {
                        let path = stroke.path(in: size)
                        if stroke.points.count == 1 {
                            context.fill(path, with: .color(stroke.ink.color))
                        } else {
                            context.stroke(
                                path, with: .color(stroke.ink.color),
                                style: StrokeStyle(
                                    lineWidth: Stroke.width(in: size), lineCap: .round, lineJoin: .round))
                        }
                    }
                }
                if session.strokes.isEmpty, let hint {
                    Text(hint)
                        .font(Fonts.text(12, .semibold))
                        .foregroundStyle(palette.background)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(palette.text.opacity(0.85)))
                        .padding(.bottom, 12)
                        .opacity(rounded > 0 ? 1 : 0)
                        .allowsHitTesting(false)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: rounded, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: rounded, style: .continuous)
                    .stroke(palette.line.opacity(rounded > 0 ? 1 : 0))
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard !session.sending, size.width > 0, size.height > 0 else { return }
                        session.draw(
                            at: CGPoint(x: value.location.x / size.width, y: value.location.y / size.height),
                            starting: !drawing)
                        drawing = true
                    }
                    .onEnded { _ in drawing = false }
            )
        }
        .accessibilityLabel(hint ?? "")
    }
}

/// The inks to draw with and Undo, on a pill.
struct Tools: View {
    @Bindable var session: FeedbackSession
    let texts: SmileyfaceFeedbackTexts
    let palette: Palette

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Ink.allCases, id: \.self) { ink in
                Button {
                    session.ink = ink
                } label: {
                    Circle()
                        .fill(ink.color)
                        .overlay(Circle().stroke(palette.line))
                        .padding(3)
                        .overlay(Circle().stroke(session.ink == ink ? palette.text : .clear, lineWidth: 2))
                        .frame(width: 30, height: 30)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(session.sending)
                .accessibilityAddTraits(session.ink == ink ? .isSelected : [])
            }
            Rectangle().fill(palette.line).frame(width: 1, height: 24).padding(.horizontal, 6)
            Button(texts.undo, action: session.undo)
                .buttonStyle(TextButtonStyle(palette: palette))
                .disabled(session.sending || session.strokes.isEmpty)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(
            Capsule().fill(palette.surface).stroke(palette.line)
                .shadow(color: palette.shadow, radius: 6, y: 2))
    }
}

/// The message, typed or dictated, and above it what went wrong or that it
/// listens.
struct Composer: View {
    @Bindable var session: FeedbackSession
    let texts: SmileyfaceFeedbackTexts
    let palette: Palette
    var writing: FocusState<Bool>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let (note, color) = note {
                Text(note).font(Fonts.text(13)).foregroundStyle(color)
            }
            HStack(alignment: .bottom, spacing: 8) {
                TextField(
                    "", text: $session.message,
                    prompt: Text(texts.message).foregroundStyle(palette.muted), axis: .vertical
                )
                .font(Fonts.text(16))
                .lineLimit(2...4)
                .textInputAutocapitalization(.sentences)
                .focused(writing)
                .disabled(session.sending)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(palette.background)
                        .stroke(
                            writing.wrappedValue ? palette.text : palette.line,
                            lineWidth: writing.wrappedValue ? 1.5 : 1)
                )
                Button {
                    Task { await session.dictate() }
                } label: {
                    Image(systemName: session.dictation.listening ? "stop.fill" : "mic")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(session.dictation.listening ? .white : palette.text)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(session.dictation.listening ? palette.error : palette.background)
                                .stroke(session.dictation.listening ? palette.error : palette.line)
                        )
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(session.sending)
                .accessibilityLabel(session.dictation.listening ? texts.stopDictating : texts.dictate)
            }
        }
    }

    private var note: (String, Color)? {
        if session.failed { return (texts.failed, palette.error) }
        if session.dictation.listening { return (texts.listening, palette.muted) }
        if session.dictation.unavailable { return (texts.speechUnavailable, palette.muted) }
        return nil
    }
}

/// A button of text, like Cancel and Undo, faded while it can't be pressed.
struct TextButtonStyle: ButtonStyle {
    let palette: Palette
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Fonts.text(16, .medium))
            .foregroundStyle(palette.text.opacity(enabled ? (configuration.isPressed ? 0.6 : 1) : 0.35))
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
    }
}

/// The send button of the smileyface app's chat composer and the website: a
/// yellow pill with the label in ink, an ink border in light mode, lighter
/// while pressed and faded while there is nothing to send.
struct SendButtonStyle: ButtonStyle {
    let palette: Palette
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let fill = configuration.isPressed ? palette.accent.mix(with: .white, by: 0.25) : palette.accent
        configuration.label
            .font(Fonts.text(15, .bold))
            .foregroundStyle(palette.onAccent)
            .padding(.horizontal, 16)
            .padding(.vertical, 7)
            .background(Capsule().fill(fill))
            .overlay(Capsule().strokeBorder(palette.dark ? fill : palette.text, lineWidth: 2))
            .opacity(enabled ? 1 : 0.45)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
    }
}
#endif
