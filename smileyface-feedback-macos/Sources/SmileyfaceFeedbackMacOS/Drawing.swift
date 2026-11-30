#if os(macOS)
import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// The inks to draw on the screenshot with, the first by default.
enum Ink: CaseIterable, Sendable {
    case red, yellow, blue, white, ink

    var rgb: (red: Double, green: Double, blue: Double) {
        switch self {
        case .red: (0xEF / 255, 0x44 / 255, 0x44 / 255)
        case .yellow: (0xFF / 255, 0xC9 / 255, 0x3C / 255)
        case .blue: (0x3B / 255, 0x82 / 255, 0xF6 / 255)
        case .white: (1, 1, 1)
        case .ink: (0x14 / 255, 0x14 / 255, 0x14 / 255)
        }
    }

    var color: Color { Color(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue) }

    var cgColor: CGColor {
        CGColor(srgbRed: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
    }
}

/// A line drawn on the screenshot, each point from 0 to 1 of its width and
/// height, from the top left.
struct Stroke: Sendable, Equatable {
    var ink: Ink
    var points: [CGPoint]

    /// The width of a line on a screenshot of [size].
    static func width(in size: CGSize) -> CGFloat { min(size.width, size.height) * 0.016 }

    /// The line on a screenshot of [size], through the middles of its points.
    func path(in size: CGSize) -> Path {
        let points = points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
        var path = Path()
        guard let first = points.first else { return path }
        if points.count == 1 {
            let radius = Self.width(in: size) / 2
            path.addEllipse(
                in: CGRect(x: first.x - radius, y: first.y - radius, width: radius * 2, height: radius * 2))
            return path
        }
        path.move(to: first)
        for index in 1..<points.count - 1 {
            let next = points[index + 1]
            let middle = CGPoint(x: (points[index].x + next.x) / 2, y: (points[index].y + next.y) / 2)
            path.addQuadCurve(to: middle, control: points[index])
        }
        path.addLine(to: points[points.count - 1])
        return path
    }
}

/// The [screenshot] with the [strokes] on it, as a PNG in its resolution.
func render(_ screenshot: CGImage, _ strokes: [Stroke]) -> Data? {
    let size = CGSize(width: screenshot.width, height: screenshot.height)
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
        let context = CGContext(
            data: nil, width: screenshot.width, height: screenshot.height, bitsPerComponent: 8,
            bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    context.draw(screenshot, in: CGRect(origin: .zero, size: size))
    // The strokes are from the top left.
    context.translateBy(x: 0, y: size.height)
    context.scaleBy(x: 1, y: -1)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.setLineWidth(Stroke.width(in: size))
    for stroke in strokes {
        context.addPath(stroke.path(in: size).cgPath)
        if stroke.points.count == 1 {
            context.setFillColor(stroke.ink.cgColor)
            context.fillPath()
        } else {
            context.setStrokeColor(stroke.ink.cgColor)
            context.strokePath()
        }
    }
    guard let image = context.makeImage() else { return nil }
    let data = NSMutableData()
    guard
        let destination = CGImageDestinationCreateWithData(
            data, UTType.png.identifier as CFString, 1, nil)
    else { return nil }
    CGImageDestinationAddImage(destination, image, nil)
    return CGImageDestinationFinalize(destination) ? data as Data : nil
}
#endif
