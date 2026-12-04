#if os(macOS)
import SwiftUI

/// Where the smiley is in a window: its center at [at], from 0 to 1 of the
/// room it has inside the margins, so it stays in its corner when the window
/// changes size.
struct SmileyPlace: Equatable {
    /// The side of the smiley, the logo of smileyface.
    static let side: CGFloat = 48
    static let margin: CGFloat = 20

    /// The bottom right corner, where the smiley starts.
    static let corner = CGPoint(x: 1, y: 1)

    /// Where the tester put it, else the bottom right.
    var at = corner

    /// Whether it is out of its corner.
    var away: Bool { at != Self.corner }

    /// The room of the smiley's center in a window of [size].
    static func room(in size: CGSize) -> CGRect {
        let inset = margin + side / 2
        return CGRect(
            x: inset, y: inset, width: max(0, size.width - 2 * inset),
            height: max(0, size.height - 2 * inset))
    }

    func center(in size: CGSize) -> CGPoint {
        let room = Self.room(in: size)
        return CGPoint(x: room.minX + at.x * room.width, y: room.minY + at.y * room.height)
    }

    /// The diameter of the button that puts the smiley back, a badge at its
    /// bottom right, and how far its center is right of and below the
    /// smiley's.
    static let resetSize: CGFloat = 24
    static let resetOffset: CGFloat = 22

    /// How far the badge reaches beyond the smiley's right and bottom edges.
    static let resetOverhang = resetOffset + resetSize / 2 - side / 2

    /// The center of the badge that puts it back, at its bottom right on
    /// either side of the window.
    func resetCenter(in size: CGSize) -> CGPoint {
        let center = center(in: size)
        return CGPoint(x: center.x + Self.resetOffset, y: center.y + Self.resetOffset)
    }

    /// The place with its center as near to [center] as the window lets it.
    static func near(_ center: CGPoint, in size: CGSize) -> SmileyPlace {
        let room = room(in: size)
        func part(_ value: CGFloat, _ start: CGFloat, _ length: CGFloat) -> CGFloat {
            length == 0 ? 0 : min(max((value - start) / length, 0), 1)
        }
        return SmileyPlace(
            at: CGPoint(
                x: part(center.x, room.minX, room.width), y: part(center.y, room.minY, room.height)))
    }
}

/// The smiley over the window: it pulses and twinkles, the tester drags it
/// anywhere in the window, and a click opens the feedback. Where the tester
/// puts it stays for the next time; away from its corner, a badge at its
/// bottom right, which moves with it, puts it back.
struct SmileyLayer: View {
    @Binding var place: SmileyPlace
    let size: CGSize
    let palette: Palette
    let texts: SmileyfaceFeedbackTexts
    let onOpen: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovered = false
    @State private var grabbed: CGPoint?
    @State private var dragging = false

    var body: some View {
        let center = place.center(in: size)
        let onRight = center.x > size.width / 2
        ZStack {
            face(center: center, onRight: onRight)
            // Over the smiley, moving with it.
            if place.away {
                ResetButton(label: texts.reset, palette: palette, action: reset)
                    .position(place.resetCenter(in: size))
                    .transition(.opacity)
            }
        }
    }

    /// Puts the smiley back into its corner, gliding there, and forgets where it was.
    private func reset() {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.36)) { place = SmileyPlace() }
        FeedbackStore.position = SmileyPlace.corner
    }

    private func face(center: CGPoint, onRight: Bool) -> some View {
        let lifted = hovered || dragging
        let labelGap = 10 + (place.away && !onRight ? SmileyPlace.resetOverhang : 0)

        return SmileyFace(palette: palette, lifted: lifted, animated: !reduceMotion)
            .scaleEffect(dragging ? 1.12 : hovered ? 1.06 : 1)
            .animation(.spring(duration: 0.25, bounce: 0.4), value: lifted)
            .overlay(alignment: onRight ? .trailing : .leading) {
                Text(texts.title)
                    .font(Fonts.text(13, .semibold))
                    .foregroundStyle(palette.background)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(palette.text).shadow(color: palette.shadow, radius: 4, y: 2))
                    .fixedSize()
                    .offset(
                        x: onRight
                            ? -(SmileyFace.canvas / 2 + SmileyPlace.side / 2 + labelGap)
                            : SmileyFace.canvas / 2 + SmileyPlace.side / 2 + labelGap
                    )
                    .opacity(hovered && !dragging ? 1 : 0)
                    .animation(.easeOut(duration: 0.15), value: hovered && !dragging)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle().inset(by: (SmileyFace.canvas - SmileyPlace.side) / 2))
            .onHover { hovered = $0 }
            .pointerStyle(dragging ? .grabActive : .link)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named(SmileyLayer.space))
                    .onChanged { value in
                        let start = grabbed ?? center
                        grabbed = start
                        if !dragging, hypot(value.translation.width, value.translation.height) > 3 {
                            dragging = true
                        }
                        guard dragging else { return }
                        place = .near(
                            CGPoint(x: start.x + value.translation.width, y: start.y + value.translation.height),
                            in: size)
                    }
                    .onEnded { _ in
                        if dragging {
                            FeedbackStore.position = place.at
                        } else {
                            onOpen()
                        }
                        grabbed = nil
                        dragging = false
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(texts.open)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, onOpen)
            .position(center)
    }

    static let space = "smileyface-feedback"
}

/// The logo of smileyface, and around it a square that pulses out of it,
/// three sparkles that twinkle one after the other, and its open eye blinks,
/// a round every 4.2 seconds.
struct SmileyFace: View {
    /// The side of the canvas, which has room for the pulse and the sparkles.
    static let canvas: CGFloat = 96

    let palette: Palette
    let lifted: Bool
    let animated: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animated)) { timeline in
            let phase =
                animated
                ? timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4.2) / 4.2
                : 0
            Canvas { context, size in
                Self.draw(in: &context, size: size, phase: phase, palette: palette, lifted: lifted)
            }
        }
        .frame(width: Self.canvas, height: Self.canvas)
    }

    static func draw(
        in context: inout GraphicsContext, size: CGSize, phase: Double, palette: Palette, lifted: Bool
    ) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let half = SmileyPlace.side / 2
        func swell(_ start: Double, _ end: Double) -> Double {
            phase < start || phase > end ? 0 : sin((phase - start) / (end - start) * .pi)
        }
        func around(_ half: CGFloat) -> CGRect {
            CGRect(x: center.x - half, y: center.y - half, width: half * 2, height: half * 2)
        }

        // The pulse.
        for start in [0.0, 0.12] {
            let t = (phase - start) / 0.5
            guard t > 0, t < 1 else { continue }
            let eased = 1 - pow(1 - t, 3)
            context.stroke(
                Logo.square(around(half * (1 + 0.6 * eased))),
                with: .color(palette.accent.opacity(0.55 * (1 - t))), lineWidth: 3 * (1 - t) + 0.5)
        }

        // The square, and its face, the open eye closing for a moment.
        var shadowed = context
        shadowed.addFilter(
            .shadow(color: .black.opacity(lifted ? 0.3 : 0.22), radius: lifted ? 8 : 4, y: lifted ? 4 : 2))
        shadowed.fill(Logo.square(around(half)), with: .color(palette.accent))
        Logo.drawFace(in: &context, rect: around(half), ink: palette.onAccent, open: 1 - 0.85 * swell(0.78, 0.84))

        // The sparkles around it, off its corners.
        for (offset, length, start) in [
            (CGPoint(x: half * 1.15, y: -half * 1.15), half * 0.36, 0.18),
            (CGPoint(x: half * 1.4, y: -half * 0.25), half * 0.22, 0.3),
            (CGPoint(x: -half * 1.2, y: -half * 0.95), half * 0.26, 0.42),
        ] {
            let t = swell(start, start + 0.22)
            guard t > 0 else { continue }
            let sparkle = Self.sparkle(
                at: CGPoint(x: center.x + offset.x, y: center.y + offset.y), length: length * t,
                angle: t * .pi / 6)
            context.fill(sparkle, with: .color(palette.accent))
            context.stroke(
                sparkle, with: .color(palette.onAccent), style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))
        }
    }

    /// A four-pointed star of [length] at [point], turned by [angle].
    static func sparkle(at point: CGPoint, length: CGFloat, angle: Double) -> Path {
        func tip(_ index: Int) -> CGPoint {
            let direction = angle + Double(index) * .pi / 2 - .pi / 2
            return CGPoint(x: point.x + cos(direction) * length, y: point.y + sin(direction) * length)
        }
        var path = Path()
        path.move(to: tip(0))
        for index in 1...4 { path.addQuadCurve(to: tip(index), control: point) }
        path.closeSubpath()
        return path
    }
}
/// The logo of smileyface, as smileyface-web and smileyface-app draw it: the
/// winking face on a yellow square, its corners rounded by 0.2237 of its
/// side, continuous as macOS rounds an icon's. Its face is in the logo's
/// units, a square of 32 from 1 to 33: the left eye open, the right one
/// winking, the smile.
enum Logo {
    static let corner: CGFloat = 0.2237
    static let yellow = Color(hex: 0xFFC93C)
    static let ink = Color(hex: 0x141414)

    /// The square of the logo that fills [rect].
    static func square(_ rect: CGRect) -> Path {
        Path(roundedRect: rect, cornerRadius: rect.width * corner, style: .continuous)
    }

    /// The face on the square of [rect] in [ink]: its left eye open by
    /// [open], from 0, closed, to 1, the wink and the smile.
    static func drawFace(in context: inout GraphicsContext, rect: CGRect, ink: Color = ink, open: CGFloat = 1) {
        let unit = rect.width / 32
        func at(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + (u - 1) * unit, y: rect.minY + (v - 1) * unit)
        }
        let eye = at(12, 14)
        context.fill(
            Path(
                ellipseIn: CGRect(
                    x: eye.x - 2 * unit, y: eye.y - 2 * unit * open, width: 4 * unit, height: 4 * unit * open)),
            with: .color(ink))
        var strokes = Path()
        strokes.move(to: at(20, 14.9))
        strokes.addCurve(to: at(24, 14.9), control1: at(20.5, 12.3), control2: at(23.5, 12.3))
        strokes.move(to: at(10.5, 20.5))
        strokes.addCurve(to: at(23.5, 20.5), control1: at(14, 24.5), control2: at(20, 24.5))
        context.stroke(strokes, with: .color(ink), style: StrokeStyle(lineWidth: 2.2 * unit, lineCap: .round))
    }
}
#endif
