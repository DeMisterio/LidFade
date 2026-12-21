import AppKit
import ServiceManagement
import FadeCore

final class Controller: ObservableObject {
    @Published var language: Language {
        didSet {
            defaults.set(language.rawValue, forKey: "language")
            onLanguageChange?()
        }
    }
    var onLanguageChange: (() -> Void)?
    @Published private(set) var enabled: Bool
    @Published var background: Bool {
        didSet {
            defaults.set(background, forKey: "background")
            NSApp.setActivationPolicy(background ? .accessory : .regular)
        }
    }
    @Published var threshold: Double {
        didSet { defaults.set(threshold, forKey: "threshold") }
    }
    @Published private(set) var angle: Int?
    @Published private(set) var missingSensor = false
    @Published private(set) var available = false
    @Published private(set) var previewing = false
    @Published private(set) var login = false
    @Published private(set) var loginNote: Phrase?
    var onStateChange: (() -> Void)?

    private let defaults: UserDefaults
    private let sampler = Sampler()
    private var light: Backlight?
    private var motion = Transition()
    private var safety = HingeGuard()
    private let session = BrightnessSession()
    private var timer: Timer?
    private var watchdog: Timer?
    private var sleeping = false
    private var waitForOpen = false
    private var lastSample = 0.0
    private var wakePending = false
    private var retry: Timer?
    private var now: Double { ProcessInfo.processInfo.systemUptime }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["enabled": true, "background": true, "threshold": 68.0])
        language = Language(preference: defaults.string(forKey: "language"))
        enabled = defaults.bool(forKey: "enabled")
        background = defaults.bool(forKey: "background")
        threshold = min(85, max(35, defaults.double(forKey: "threshold")))
        session.onBaselineChange = { [weak self] value in
            self?.defaults.set(value, forKey: "restoreLevel")
        }
    }

    func start() {
        refreshLogin()
        reconnect()
        resumeSensor()
    }

    func refreshLogin() {
        let status = SMAppService.mainApp.status
        login = status == .enabled || status == .requiresApproval
        loginNote = status == .requiresApproval ? .approval : nil
    }

    func setLogin(_ value: Bool) {
        do {
            if value { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            refreshLogin()
        } catch {
            refreshLogin()
            loginNote = .loginError
        }
    }

    func toggle() {
        enabled.toggle()
        defaults.set(enabled, forKey: "enabled")
        stopEffect()
        angle = nil
        missingSensor = false
        waitForOpen = false
        safety = HingeGuard()
        if enabled { resumeSensor() }
        else { sampler.stop() }
        onStateChange?()
    }

    private func resumeSensor() {
        guard enabled, !sleeping else { return }
        lastSample = now
        sampler.start { [weak self] value in self?.sample(value) }
    }

    private func sample(_ value: Int?) {
        lastSample = now
        if angle != value { angle = value }
        if missingSensor != (value == nil) { missingSensor = value == nil }
        guard available else { return }
        let target = safety.target(degrees: value, start: threshold, at: now)
        if waitForOpen {
            if let value, Double(value) >= threshold { waitForOpen = false }
            return
        }
        motion.follow(target, at: now)
        if motion.animating { animate() }
        if target > 0 && watchdog == nil {
            watchdog = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
                guard let self, self.now - self.lastSample > 0.8 else { return }
                self.stopEffect()
            }
        } else if target == 0 {
            watchdog?.invalidate()
            watchdog = nil
        }
    }

    func preview() {
        guard !sleeping, available, !previewing, session.original == nil else { return }
        previewing = true
        motion.preview(at: now)
        animate()
    }

    private func animate() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in self?.frame() }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func frame() {
        motion.advance(to: now)
        let result = session.apply(progress: motion.progress, to: light)
        switch result {
        case .unavailable:
            resetAnimation()
            available = false
            scheduleRetry()
        case .overridden:
            waitForOpen = true
            resetAnimation()
        case .success:
            if !motion.animating {
                timer?.invalidate()
                timer = nil
                previewing = false
            }
        }
    }

    private func resetAnimation() {
        timer?.invalidate()
        timer = nil
        watchdog?.invalidate()
        watchdog = nil
        previewing = false
        motion = Transition()
    }

    private func stopEffect() {
        resetAnimation()
        wakePending = false
        if session.apply(progress: 0, to: light) == .unavailable { scheduleRetry() }
    }

    func sleep() {
        guard !sleeping else { return }
        sleeping = true
        sampler.stop()
        retry?.invalidate()
        retry = nil
        wakePending = enabled && session.original != nil && !previewing
        if !wakePending { stopEffect() }
        resetAnimation()
        session.reconnect()
    }

    func wake() {
        guard sleeping else { return }
        sleeping = false
        safety = HingeGuard()
        reconnect()
        resumeSensor()
    }

    func reconnect() {
        guard !sleeping else { return }
        retry?.invalidate()
        retry = nil
        light = Backlight()
        guard let light, let current = light.read() else {
            available = false
            if session.original != nil { wakePending = enabled && !previewing }
            resetAnimation()
            scheduleRetry()
            return
        }
        available = true
        if wakePending && enabled {
            wakePending = false
            session.reconnect()
            motion.reveal(at: now)
            frame()
            if available { animate() }
        } else if session.original != nil && timer == nil && motion.progress == 0 {
            stopEffect()
        } else if session.original == nil, let saved = defaults.object(forKey: "restoreLevel") as? Double {
            // Recover from a previous interruption only if still visibly dimmed.
            if current < saved && !light.write(saved) { scheduleRetry(); return }
            defaults.removeObject(forKey: "restoreLevel")
        }
    }

    private func scheduleRetry() {
        guard !sleeping, retry == nil else { return }
        retry = Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { [weak self] _ in
            self?.reconnect()
        }
    }

    func finish() {
        sampler.stop()
        stopEffect()
        retry?.invalidate()
    }
}
