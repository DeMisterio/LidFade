import Foundation

public protocol BrightnessDevice: AnyObject {
    func read() -> Double?
    func write(_ value: Double) -> Bool
}
extension Backlight: BrightnessDevice {}

/// Own the brightness only between leaving and returning to the normal lid angle.
public final class BrightnessSession {
    public enum Result { case success, unavailable, overridden }
    public private(set) var original: Double?
    public private(set) var lastWrite: Double?
    public var onBaselineChange: ((Double?) -> Void)?

    public init() {}

    public func release() {
        lastWrite = nil
        original = nil
        onBaselineChange?(nil)
    }

    /// Keep the baseline while the panel is disconnected or asleep.
    public func reconnect() { lastWrite = nil }

    @discardableResult
    public func apply(progress: Double, to device: BrightnessDevice?) -> Result {
        if original == nil && progress == 0 { return .success }
        guard let device, let actual = device.read(), (0...1).contains(actual) else { return .unavailable }
        if let lastWrite, abs(actual - lastWrite) > 0.035 {
            // A brightness key or Control Center takes precedence.
            release()
            return .overridden
        }
        if original == nil {
            original = actual
            onBaselineChange?(actual)
        }
        guard let original else { return .unavailable }
        let value = original * (1 - min(1, max(0, progress)))
        if progress == 0 || progress == 1 || abs(actual - value) >= 0.0005 {
            guard device.write(value) else { return .unavailable }
            lastWrite = value
        }
        if progress == 0 { release() }
        return .success
    }
}
