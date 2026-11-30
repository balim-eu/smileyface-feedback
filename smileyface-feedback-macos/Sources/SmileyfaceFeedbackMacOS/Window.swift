#if os(macOS)
import AppKit
import SwiftUI

/// The window of the view, which the feedback takes its screenshot of.
@MainActor
final class WindowHolder {
    weak var window: NSWindow?
}

/// Tells the window it is in, in the background of a view.
struct WindowReader: NSViewRepresentable {
    let holder: WindowHolder

    func makeNSView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.holder = holder
        return view
    }

    func updateNSView(_ view: ReaderView, context: Context) {
        view.holder = holder
        holder.window = view.window
    }

    final class ReaderView: NSView {
        var holder: WindowHolder?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            holder?.window = window
        }
    }
}

/// What the content of [window] shows, in the resolution of its screen.
@MainActor
func capture(_ window: NSWindow) -> CGImage? {
    guard let view = window.contentView,
        let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)
    else { return nil }
    view.cacheDisplay(in: view.bounds, to: bitmap)
    return bitmap.cgImage
}
#endif
