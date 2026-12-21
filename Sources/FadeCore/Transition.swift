import Foundation

private func unit(_ x: Double) -> Double { min(1, max(0, x)) }
private func ease(_ x: Double) -> Double {
    let v = unit(x)
    return v * v * (3 - 2 * v)
}


/// All times are monotonic seconds. Delayed or dropped frames don't extend a transition.
public struct Transition {
    public static let previewDuration = 1.65
    public static let revealDuration = 0.68
    private enum Sequence {
        case preview(Double)
        case reveal(Double)
    }
    private var sequence: Sequence?
    private var lastTime: Double?
    public private(set) var progress = 0.0
    public private(set) var target = 0.0
    public var animating: Bool { sequence != nil || progress != target }

    public init() {}

    public static func position(degrees: Int, start: Double) -> Double {
        let start = min(85, max(35, start))
        return ease((start - Double(degrees)) / (start - 10))
    }

    public mutating func follow(_ value: Double, at time: Double) {
        if !animating { lastTime = time }
        target = unit(value)
    }

    public mutating func preview(at time: Double) {
        sequence = .preview(time)
    }

    public mutating func reveal(at time: Double) {
        progress = 1
        sequence = .reveal(time)
    }

    public mutating func advance(to time: Double) {
        let dt = max(0, time - (lastTime ?? time))
        lastTime = time
        var floor = 0.0
        switch sequence {
        case let .preview(start):
            let t = (time - start) / Self.previewDuration
            floor = ease(min(t, 1 - t) / 0.46)
            if t >= 1 { sequence = nil }
        case let .reveal(start):
            let t = (time - start) / Self.revealDuration
            floor = 1 - ease(t)
            if t >= 1 { sequence = nil }
        case nil:
            let lag = target > progress ? 0.028 : 0.052
            progress += (target - progress) * (1 - exp(-dt / lag))
            if abs(progress - target) < 0.001 { progress = target }
            return
        }
        progress = max(target, floor)
    }
}

/// Loss of samples, a faulty zero reading or a frozen near-closed sensor must
/// never leave the user looking at a black screen indefinitely.
public struct HingeGuard {
    private var darkSince: Double?
    private var cleared = false
    public init() {}

    public mutating func target(degrees: Int?, start: Double, at time: Double) -> Double {
        guard let degrees, (0...180).contains(degrees) else {
            darkSince = nil
            return 0
        }
        let value = Transition.position(degrees: degrees, start: start)
        if value < 0.75 {
            darkSince = nil
            cleared = false
        } else if darkSince == nil {
            darkSince = time
        } else if let darkSince, time - darkSince >= 3 {
            cleared = true
        }
        return cleared ? 0 : value
    }
}
