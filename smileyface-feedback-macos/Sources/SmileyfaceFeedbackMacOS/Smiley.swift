#if os(macOS)
import SwiftUI

/// Where the smiley is in a window: its center at [at], from 0 to 1 of the
/// room it has inside the margins, so it stays in its corner when the window
/// changes size.
struct SmileyPlace: Equatable {
    static let diameter: CGFloat = 48
    static let margin: CGFloat = 20

    /// The bottom right corner, where the smiley starts.
    static let corner = CGPoint(x: 1, y: 1)

    /// Where the tester put it, else the bottom right.
    var at = corner

    /// Whether it is out of its corner.
    var away: Bool { at != Self.corner }

    /// The room of the smiley's center in a window of [size].
    static func room(in size: CGSize) -> CGRect {
        let inset = margin + diameter / 2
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
    static let resetOverhang = resetOffset + resetSize / 2 - diameter / 2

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
                            ? -(SmileyFace.canvas / 2 + SmileyPlace.diameter / 2 + labelGap)
                            : SmileyFace.canvas / 2 + SmileyPlace.diameter / 2 + labelGap
                    )
                    .opacity(hovered && !dragging ? 1 : 0)
                    .animation(.easeOut(duration: 0.15), value: hovered && !dragging)
                    .allowsHitTesting(false)
            }
            .contentShape(Circle().inset(by: (SmileyFace.canvas - SmileyPlace.diameter) / 2))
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

/// The yellow face with its eyes and smile, and around it a ring that pulses
/// out of it, three sparkles that twinkle one after the other and a blink, a
/// round every 4.2 seconds.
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
        let radius = SmileyPlace.diameter / 2
        func swell(_ start: Double, _ end: Double) -> Double {
            phase < start || phase > end ? 0 : sin((phase - start) / (end - start) * .pi)
        }
        func circle(_ radius: CGFloat, at point: CGPoint = center) -> Path {
            Path(
                ellipseIn: CGRect(
                    x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        }

        // The pulse.
        for start in [0.0, 0.12] {
            let t = (phase - start) / 0.5
            guard t > 0, t < 1 else { continue }
            let eased = 1 - pow(1 - t, 3)
            context.stroke(
                circle(radius * (1 + 0.6 * eased)), with: .color(palette.accent.opacity(0.55 * (1 - t))),
                lineWidth: 3 * (1 - t) + 0.5)
        }

        // The face.
        var shadowed = context
        shadowed.addFilter(
            .shadow(color: .black.opacity(lifted ? 0.3 : 0.22), radius: lifted ? 8 : 4, y: lifted ? 4 : 2))
        shadowed.fill(circle(radius), with: .color(palette.accent))
        context.stroke(circle(radius - 1), with: .color(palette.onAccent), lineWidth: 2)

        // The eyes, which close for a moment.
        let open = 1 - 0.85 * swell(0.78, 0.84)
        for side in [-1.0, 1.0] {
            let eye = CGPoint(x: center.x + side * radius * 0.32, y: center.y - radius * 0.2)
            context.fill(
                Path(
                    ellipseIn: CGRect(
                        x: eye.x - radius * 0.09, y: eye.y - radius * 0.15 * open, width: radius * 0.18,
                        height: radius * 0.3 * open)),
                with: .color(palette.onAccent))
        }

        // The smile.
        var smile = Path()
        smile.addArc(
            center: CGPoint(x: center.x, y: center.y - radius * 0.05), radius: radius * 0.52,
            startAngle: .radians(0.2 * .pi), endAngle: .radians(0.8 * .pi), clockwise: false)
        context.stroke(
            smile, with: .color(palette.onAccent),
            style: StrokeStyle(lineWidth: radius * 0.12, lineCap: .round))

        // The sparkles around it.
        for (offset, length, start) in [
            (CGPoint(x: radius * 0.95, y: -radius * 0.95), radius * 0.36, 0.18),
            (CGPoint(x: radius * 1.32, y: -radius * 0.25), radius * 0.22, 0.3),
            (CGPoint(x: -radius * 1.05, y: -radius * 0.8), radius * 0.26, 0.42),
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
#endif
