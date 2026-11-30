#if os(macOS)
import SwiftUI

/// The sizes of the dialog in a window of [window] for a screenshot of
/// [ratio]: the screenshot beside the message from a width of 760 on, the
/// message as high as the screenshot there, else the message below it; as
/// large as the window lets it be.
struct DialogLayout: Equatable {
    static let composerWidth: CGFloat = 340
    static let padding = EdgeInsets(top: 20, leading: 24, bottom: 24, trailing: 24)
    /// The height of the message under the screenshot: three lines, and its foot.
    static let narrowComposer: CGFloat = 3 * 22 + 6 + 36 + 22
    /// The height of who sends it above the message, and the gap to it.
    static let account: CGFloat = 36 + 16

    var card: CGFloat
    var wide: Bool
    var screenshot: CGSize

    init(window: CGSize, ratio: CGFloat) {
        card = max(0, min(window.width - 64, 1080))
        wide = card >= 760
        let height = max(0, min(window.height - 64, 760))
        // The header, the inks, the footer, their gaps and the padding.
        let chrome: CGFloat = 40 + 16 + 14 + 44 + 16 + 44 + 44
        let width =
            card - Self.padding.leading - Self.padding.trailing - (wide ? 24 + Self.composerWidth : 0)
        let room = CGSize(
            width: max(0, width),
            height: max(0, height - chrome - (wide ? 0 : 14 + Self.narrowComposer + Self.account)))
        let fitted =
            room.width / max(ratio, 0.01) <= room.height
            ? CGSize(width: room.width, height: room.width / max(ratio, 0.01))
            : CGSize(width: room.height * ratio, height: room.height)
        screenshot = CGSize(width: fitted.width.rounded(.down), height: fitted.height.rounded(.down))
    }
}

/// The feedback in a dialog in the middle of the window: the screenshot
/// zooms from the window into it to be drawn on, beside or under the message,
/// with Cancel and Send at the bottom. Escape and a click beside it close it,
/// Cmd-Return sends.
struct FeedbackDialog: View {
    @Bindable var session: FeedbackSession
    let texts: SmileyfaceFeedbackTexts
    let palette: Palette
    let window: CGSize
    /// Whether it is open, rather than opening or closing.
    let shown: Bool
    let zoom: Namespace.ID
    let accounts: FeedbackAccounts
    let enableLogin: Bool
    let onClose: () -> Void
    let onSend: () -> Void

    @FocusState private var writing: Bool

    var body: some View {
        let layout = DialogLayout(window: window, ratio: session.ratio)
        ZStack {
            palette.barrier
                .opacity(shown ? 1 : 0)
                .contentShape(Rectangle())
                .onTapGesture { if !session.sending { onClose() } }
                .accessibilityHidden(true)
            card(layout)
                .opacity(shown ? 1 : 0)
                .offset(y: shown ? 0 : 12)
            // Where the screenshot zooms from: the whole window.
            Color.clear
                .matchedGeometryEffect(id: Zoom.window, in: zoom, isSource: true)
                .allowsHitTesting(false)
            ScreenshotCanvas(
                session: session, hint: texts.hint, palette: palette, rounded: shown ? 14 : 0
            )
            .matchedGeometryEffect(id: shown ? Zoom.slot : Zoom.window, in: zoom, isSource: false)
            .shadow(color: palette.shadow.opacity(shown ? 0.6 : 0), radius: 8, y: 4)
        }
        .font(Fonts.text(15))
        .foregroundStyle(palette.text)
        .onExitCommand { if !session.sending { onClose() } }
        .onChange(of: shown) { _, shown in writing = shown }
    }

    private func card(_ layout: DialogLayout) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(texts.title).font(Fonts.heading(24))
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.muted)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(session.sending)
                .accessibilityLabel(texts.close)
            }
            .frame(height: 40)
            if layout.wide {
                HStack(alignment: .top, spacing: 24) {
                    VStack(spacing: 14) {
                        slot(layout)
                        Tools(session: session, texts: texts, palette: palette)
                    }
                    .frame(maxWidth: .infinity)
                    // Who sends it and the message, as high as the screenshot.
                    VStack(spacing: 12) {
                        account
                        Composer(session: session, texts: texts, palette: palette, writing: $writing)
                            .frame(maxHeight: .infinity)
                    }
                    .frame(width: DialogLayout.composerWidth, height: max(200, layout.screenshot.height))
                }
            } else {
                slot(layout).frame(maxWidth: .infinity)
                Tools(session: session, texts: texts, palette: palette).frame(maxWidth: .infinity)
                account
                Composer(session: session, texts: texts, palette: palette, writing: $writing)
                    .frame(height: DialogLayout.narrowComposer)
            }
            HStack(spacing: 8) {
                Keycaps(keys: ["⌘", "Return"], palette: palette)
                Spacer()
                Button(texts.cancel, action: onClose)
                    .buttonStyle(TextButtonStyle(palette: palette))
                    .keyboardShortcut(.cancelAction)
                    .disabled(session.sending)
                Button(session.sending ? texts.sending : texts.send, action: onSend)
                    .buttonStyle(SendButtonStyle(palette: palette))
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(!session.canSend)
            }
            .frame(height: 44)
        }
        .padding(DialogLayout.padding)
        .frame(width: layout.card)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(palette.surface)
                .stroke(palette.line)
                .shadow(color: palette.shadow, radius: 32, y: 12)
        }
    }

    /// Who sends it: the account signed in, else Anonymous.
    private var account: some View {
        AccountPanel(accounts: accounts, enabled: enableLogin, texts: texts, palette: palette)
    }

    /// Where the screenshot zooms to.
    private func slot(_ layout: DialogLayout) -> some View {
        Color.clear
            .frame(width: layout.screenshot.width, height: layout.screenshot.height)
            .matchedGeometryEffect(id: Zoom.slot, in: zoom, isSource: true)
    }
}

enum Zoom: Hashable {
    case window, slot
}

/// The screenshot to draw on, with the hint until there is a line.
struct ScreenshotCanvas: View {
    @Bindable var session: FeedbackSession
    let hint: String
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
                if session.strokes.isEmpty {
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
            .pointerStyle(.rectSelection)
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
        .accessibilityLabel(hint)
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

/// The message, typed or dictated, in a field with what went wrong or that
/// it listens and the microphone at its foot. It fills the height it has:
/// beside the screenshot as high as it, under it a few lines.
struct Composer: View {
    @Bindable var session: FeedbackSession
    let texts: SmileyfaceFeedbackTexts
    let palette: Palette
    var writing: FocusState<Bool>.Binding

    var body: some View {
        let focused = writing.wrappedValue
        VStack(alignment: .leading, spacing: 6) {
            TextEditor(text: $session.message)
                .font(Fonts.text(16))
                .lineSpacing(3)
                .textEditorStyle(.plain)
                .scrollContentBackground(.hidden)
                .focused(writing)
                .disabled(session.sending)
                .frame(maxHeight: .infinity)
                .overlay(alignment: .topLeading) {
                    if session.message.isEmpty {
                        Text(texts.message)
                            .font(Fonts.text(16))
                            .foregroundStyle(palette.muted)
                            .padding(.leading, 5)
                            .allowsHitTesting(false)
                    }
                }
            HStack(spacing: 8) {
                Text(note?.0 ?? "")
                    .font(Fonts.text(13, .medium))
                    .foregroundStyle(note?.1 ?? palette.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    Task { await session.dictate() }
                } label: {
                    Image(systemName: session.dictation.listening ? "stop.fill" : "mic")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(session.dictation.listening ? .white : palette.text)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(session.dictation.listening ? palette.error : .clear))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(session.sending)
                .accessibilityLabel(session.dictation.listening ? texts.stopDictating : texts.dictate)
            }
        }
        .padding(EdgeInsets(top: 14, leading: 12, bottom: 8, trailing: 8))
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(palette.background)
                .stroke(focused ? palette.focus : palette.line)
        }
        // The ring around it while it has the focus.
        .background {
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .fill(palette.focusRing)
                .padding(-3)
                .opacity(focused ? 1 : 0)
        }
        .animation(.easeOut(duration: 0.15), value: focused)
        .contentShape(Rectangle())
        .onTapGesture { writing.wrappedValue = true }
    }

    private var note: (String, Color)? {
        if session.failed { return (texts.failed, palette.error) }
        if session.dictation.listening { return (texts.listening, palette.muted) }
        if session.dictation.unavailable { return (texts.speechUnavailable, palette.muted) }
        return nil
    }
}

/// The keys that send, as keycaps.
struct Keycaps: View {
    let keys: [String]
    let palette: Palette

    var body: some View {
        HStack(spacing: 4) {
            ForEach(keys, id: \.self) { key in
                Text(key)
                    .font(Fonts.text(12, .semibold))
                    .foregroundStyle(palette.muted)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .frame(minWidth: 26)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(palette.background)
                            .stroke(palette.line))
            }
        }
        .accessibilityHidden(true)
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
            .contentShape(.focusEffect, RoundedRectangle(cornerRadius: 10, style: .continuous))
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
            .contentShape(Capsule())
            .contentShape(.focusEffect, Capsule())
    }
}
#endif
