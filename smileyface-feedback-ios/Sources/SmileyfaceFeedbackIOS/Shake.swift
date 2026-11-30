#if os(iOS)
import CoreMotion
import Foundation

/// Tells a shake from the other moves of the device: a force of 2.7 g, at
/// most one a second.
struct ShakeFilter {
    var last: TimeInterval?

    /// Whether the acceleration [x], [y], [z] in g at [time] in seconds is a
    /// shake.
    mutating func isShake(x: Double, y: Double, z: Double, at time: TimeInterval) -> Bool {
        guard (x * x + y * y + z * z).squareRoot() >= 2.7 else { return false }
        if let last, time - last < 1 { return false }
        last = time
        return true
    }
}

/// Calls its handler on the main actor when the device is shaken, from the
/// accelerometer, which the Simulator has none of.
@MainActor
final class ShakeDetector {
    private let motion = CMMotionManager()
    private let queue = OperationQueue()

    func start(onShake: @escaping @MainActor () -> Void) {
        guard motion.isAccelerometerAvailable, !motion.isAccelerometerActive else { return }
        motion.accelerometerUpdateInterval = 1.0 / 50
        var filter = ShakeFilter()
        motion.startAccelerometerUpdates(to: queue) { data, _ in
            guard let data else { return }
            let acceleration = data.acceleration
            if filter.isShake(x: acceleration.x, y: acceleration.y, z: acceleration.z, at: data.timestamp) {
                Task { @MainActor in onShake() }
            }
        }
    }

    func stop() {
        motion.stopAccelerometerUpdates()
    }
}
#endif
