#if os(iOS)
import SwiftUI

/// The intro as the app opens, in the middle of the screen over the dimmed app: to shake the device for feedback, a
/// checkbox that keeps it away from then on, and Got it. Got it, a tap beside it and a shake, which opens the
/// feedback, take it away.
struct ShakeIntro: View {
    let texts: SmileyfaceFeedbackTexts
    let palette: Palette
    @Binding var dontShowAgain: Bool
    let onGotIt: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "iphone.gen3.radiowaves.left.and.right")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(palette.onAccent)
                    .symbolEffect(.wiggle.byLayer, options: .repeat(.periodic(delay: 1.6)), isActive: !reduceMotion)
                    .frame(width: 44, height: 44)
                    // The square of smileyface's logo, its corners 0.2237 of its side.
                    .background(RoundedRectangle(cornerRadius: 44 * 0.2237, style: .continuous).fill(palette.accent))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(texts.shakeTitle)
                        .font(Fonts.heading(17))
                        .accessibilityAddTraits(.isHeader)
                    Text(texts.shakeBody)
                        .font(Fonts.text(14))
                        .foregroundStyle(palette.muted)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 12) {
                Button {
                    dontShowAgain.toggle()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: dontShowAgain ? "checkmark.square.fill" : "square")
                            .font(.system(size: 18))
                            .foregroundStyle(dontShowAgain ? palette.text : palette.muted)
                        Text(texts.dontShowAgain)
                            .font(Fonts.text(13, .medium))
                            .foregroundStyle(palette.muted)
                    }
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(texts.dontShowAgain)
                .accessibilityAddTraits(dontShowAgain ? [.isSelected] : [])
                Spacer(minLength: 0)
                Button(texts.gotIt, action: onGotIt)
                    .buttonStyle(SendButtonStyle(palette: palette))
            }
        }
        .foregroundStyle(palette.text)
        .padding(EdgeInsets(top: 18, leading: 18, bottom: 14, trailing: 14))
        .frame(maxWidth: 420)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(palette.surface)
                .stroke(palette.line)
                .shadow(color: palette.shadow, radius: 20, y: 12)
        }
        .accessibilityElement(children: .contain)
    }
}
#endif
