#if os(macOS)
import SwiftUI

/// The intro as the app opens, a dialog in the middle of the window over the dimmed window: what the smiley does, a
/// checkbox that keeps it away from then on, and Got it. Got it, Escape, a click beside it and the feedback opening
/// take it away.
struct IntroLayer: View {
    let texts: SmileyfaceFeedbackTexts
    let palette: Palette
    @Binding var dontShowAgain: Bool
    let onClose: () -> Void

    var body: some View {
        ZStack {
            palette.barrier
                .contentShape(Rectangle())
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)
            IntroCard(texts: texts, palette: palette, dontShowAgain: $dontShowAgain, onGotIt: onClose)
                .frame(maxWidth: 420)
                .padding(16)
        }
        .onExitCommand(perform: onClose)
    }
}

/// The card of the intro.
struct IntroCard: View {
    let texts: SmileyfaceFeedbackTexts
    let palette: Palette
    @Binding var dontShowAgain: Bool
    let onGotIt: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                SmileyPicture()
                    .frame(width: 44, height: 44)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(texts.smileyTitle)
                        .font(Fonts.heading(17))
                        .accessibilityAddTraits(.isHeader)
                    Text(texts.smileyBody)
                        .font(Fonts.text(14))
                        .foregroundStyle(palette.muted)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 12) {
                Toggle(isOn: $dontShowAgain) {
                    Text(texts.dontShowAgain)
                        .font(Fonts.text(13, .medium))
                        .foregroundStyle(palette.muted)
                }
                .toggleStyle(.checkbox)
                Spacer(minLength: 0)
                Button(texts.gotIt, action: onGotIt)
                    .buttonStyle(SendButtonStyle(palette: palette))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .foregroundStyle(palette.text)
        .padding(EdgeInsets(top: 20, leading: 20, bottom: 16, trailing: 16))
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(palette.surface)
                .stroke(palette.line)
                .shadow(color: palette.shadow, radius: 20, y: 12)
        }
        .accessibilityElement(children: .contain)
    }
}

/// The smiley as it is over the window, the picture of the intro.
struct SmileyPicture: View {
    var body: some View {
        Canvas { context, size in
            let s = size.width / 48
            let ink = Color(hex: 0x141414)
            let face = Path(ellipseIn: CGRect(x: 2 * s, y: 2 * s, width: 44 * s, height: 44 * s))
            context.fill(face, with: .color(Color(hex: 0xFFC93C)))
            context.stroke(face, with: .color(ink), lineWidth: 2 * s)
            for x in [16.3, 31.7] {
                context.fill(
                    Path(ellipseIn: CGRect(x: (x - 2.2) * s, y: 15.6 * s, width: 4.4 * s, height: 7.2 * s)),
                    with: .color(ink))
            }
            var smile = Path()
            smile.addArc(
                center: CGPoint(x: 24 * s, y: 22.8 * s), radius: 12.5 * s, startAngle: .radians(0.2 * .pi),
                endAngle: .radians(0.8 * .pi), clockwise: false)
            context.stroke(smile, with: .color(ink), style: StrokeStyle(lineWidth: 2.9 * s, lineCap: .round))
        }
    }
}

/// At the bottom right of the smiley away from its corner: puts it back.
struct ResetButton: View {
    let label: String
    let palette: Palette
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            CornerArrow()
                .stroke(palette.text, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .frame(width: 12, height: 12)
                .frame(width: SmileyPlace.resetSize, height: SmileyPlace.resetSize)
                .background(
                    Circle().fill(palette.surface).stroke(palette.line)
                        .shadow(color: palette.shadow, radius: 4, y: 2)
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }
}

/// An arrow into the bottom right corner.
struct CornerArrow: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 16
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * s, y: rect.minY + y * s) }
        var path = Path()
        path.move(to: point(4, 4))
        path.addLine(to: point(11, 11))
        path.move(to: point(11, 5.5))
        path.addLine(to: point(11, 11))
        path.addLine(to: point(5.5, 11))
        path.move(to: point(14, 2))
        path.addLine(to: point(14, 14))
        path.addLine(to: point(2, 14))
        return path
    }
}
#endif
