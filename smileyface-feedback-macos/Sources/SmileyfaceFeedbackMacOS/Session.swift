#if os(macOS)
import CoreGraphics
import Foundation
import Observation

/// One feedback, from the screenshot to sending it: the lines on the
/// screenshot, the message, typed or dictated, and whether it is being sent.
@MainActor
@Observable
final class FeedbackSession {
    /// The screenshot of the window.
    let screenshot: CGImage

    var strokes: [Stroke] = []

    /// The ink new lines are drawn with.
    var ink = Ink.red

    var message = ""

    private(set) var sending = false

    /// Whether the last send failed.
    private(set) var failed = false

    let dictation = Dictation()

    @ObservationIgnored private let deliver: @MainActor (String, Data) async -> Bool

    init(screenshot: CGImage, send: @escaping @MainActor (String, Data) async -> Bool) {
        self.screenshot = screenshot
        deliver = send
    }

    /// The width over the height of the screenshot.
    var ratio: CGFloat { CGFloat(screenshot.width) / CGFloat(max(screenshot.height, 1)) }

    /// Whether there is a message and nothing that stands in the way.
    var canSend: Bool { !sending && !dictation.listening && !trimmed.isEmpty }

    private var trimmed: String { message.trimmingCharacters(in: .whitespacesAndNewlines) }

    func draw(at point: CGPoint, starting: Bool) {
        if starting || strokes.isEmpty {
            strokes.append(Stroke(ink: ink, points: [point]))
        } else {
            strokes[strokes.count - 1].points.append(point)
        }
    }

    func undo() {
        if !strokes.isEmpty { strokes.removeLast() }
    }

    func dictate() async {
        if dictation.listening {
            dictation.stop()
        } else {
            await dictation.start(after: message) { [weak self] text in self?.message = text }
        }
    }

    /// Sends the message and the screenshot with its lines; whether it was
    /// sent. It stays sending once sent, until whoever shows it closes it.
    func send() async -> Bool {
        guard canSend else { return false }
        sending = true
        failed = false
        let screenshot = screenshot
        let strokes = strokes
        let png = await Task.detached(priority: .userInitiated) { render(screenshot, strokes) }.value
        let sent = if let png { await deliver(trimmed, png) } else { false }
        if !sent {
            sending = false
            failed = true
        }
        return sent
    }
}
#endif
