import SwiftUI
import AppKit
import FadeCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let model = Controller()
    private var item: NSStatusItem!
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(model.background ? .accessory : .regular)
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.target = self
        item.button?.action = #selector(click)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        model.onStateChange = { [weak self] in self?.updateIcon() }
        model.onLanguageChange = { [weak self] in
            guard let self else { return }
            self.window?.title = self.model.language.text(.settings)
            self.updateIcon()
            self.installMenu()
        }
        updateIcon()
        installMenu()
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification] {
            center.addObserver(self, selector: #selector(sleep), name: name, object: nil)
        }
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification] {
            center.addObserver(self, selector: #selector(wake), name: name, object: nil)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(screens),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        model.start()
        if !model.background || !model.login {
            showSettings()
        }
    }

    private func installMenu() {
        let bar = NSMenu()
        let app = NSMenuItem()
        bar.addItem(app)
        let menu = NSMenu()
        menu.addItem(withTitle: model.language.text(.settingsMenu), action: #selector(showSettings), keyEquivalent: ",").target = self
        menu.addItem(withTitle: model.language.text(.closeWindow), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        menu.addItem(.separator())
        menu.addItem(withTitle: model.language.text(.quitApp), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        app.submenu = menu
        NSApp.mainMenu = bar
    }

    @objc private func click() {
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            showSettings()
        } else {
            model.toggle()
        }
    }

    private func updateIcon() {
        let label = model.language.text(model.enabled ? .active : .inactive)
        let image = NSImage(systemSymbolName: model.enabled ? "sun.max.fill" : "sun.min", accessibilityDescription: label)
        image?.isTemplate = true
        item.button?.image = image
        item.button?.toolTip = label + " · " + model.language.text(.tooltip)
    }

    @objc private func showSettings() {
        if window == nil {
            let host = NSHostingController(rootView: Settings(model: model))
            host.sizingOptions = [.preferredContentSize, .intrinsicContentSize]
            let window = NSWindow(contentViewController: host)
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.title = model.language.text(.settings)
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            self.window = window
        }
        model.refreshLogin()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func windowWillClose(_ notification: Notification) {
        if !model.background { NSApp.terminate(nil) }
    }
    func applicationDidBecomeActive(_ notification: Notification) { model.refreshLogin() }
    @objc private func sleep(_ note: Notification) { model.sleep() }
    @objc private func wake(_ note: Notification) { model.wake() }
    @objc private func screens(_ note: Notification) { model.reconnect() }
    func applicationWillTerminate(_ notification: Notification) { model.finish() }
}

if CommandLine.arguments.contains("--diagnose") {
    let hinge = Hinge()
    let angle = hinge.read()
    let value = Backlight()?.read()
    print("Lid angle:", angle.map { "\($0)°" } ?? "unavailable")
    print("Built-in brightness:", value.map { String(format: "%.2f%%", $0 * 100) } ?? "unavailable")
    exit(angle != nil && value != nil ? 0 : 1)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
