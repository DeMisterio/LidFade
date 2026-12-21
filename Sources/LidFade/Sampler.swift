import Foundation
import FadeCore

/// Serializes HID operations off the UI thread, including reconnection on wake.
final class Sampler {
    private let queue = DispatchQueue(label: "io.github.demisterio.LidFade.hinge", qos: .userInitiated)
    private let hinge = Hinge()
    private var timer: DispatchSourceTimer?
    private var failures = 0
    private var previous: Int?
    private var movingUntil = 0.0
    private var generation = 0

    // Called on the main queue. A generation prevents stale callbacks after a pause.
    func start(onSample: @escaping (Int?) -> Void) {
        stop()
        let run = generation
        queue.async { [self] in
            let timer = DispatchSource.makeTimerSource(queue: queue)
            self.timer = timer
            timer.setEventHandler { [weak self] in
                guard let self else { return }
                let angle = self.hinge.read()
                let now = ProcessInfo.processInfo.systemUptime
                if let angle {
                    if let previous = self.previous, previous != angle { self.movingUntil = now + 0.6 }
                    self.previous = angle
                    self.failures = 0
                } else {
                    self.failures += 1
                    if self.failures >= 3 { self.hinge.close() }
                }
                let lost = self.failures >= 3
                if angle != nil || lost {
                    DispatchQueue.main.async { [weak self] in
                        guard self?.generation == run else { return }
                        onSample(angle)
                    }
                }
                let fast = now < self.movingUntil || (angle ?? 180) < 85
                let interval = lost ? 3000 : (fast || angle == nil ? 16 : 85)
                self.timer?.schedule(deadline: .now() + .milliseconds(interval),
                                     leeway: .milliseconds(fast ? 1 : 5))
            }
            timer.schedule(deadline: .now())
            timer.resume()
        }
    }

    func stop() {
        generation += 1
        queue.async { [self] in
            timer?.cancel()
            timer = nil
            hinge.close()
            previous = nil
            movingUntil = 0
            failures = 0
        }
    }
}
