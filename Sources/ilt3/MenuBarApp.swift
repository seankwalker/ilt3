import AppKit
import Carbon.HIToolbox

@main
@MainActor
final class MenuBarApp: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let manager = WindowManager()
    private lazy var shortcuts = Shortcuts { [weak self] action in self?.perform(action) }
    private let preferences = Preferences()
    private lazy var settings = SettingsWindow(preferences: preferences)
    private lazy var overlay = ActionOverlay()
    private var accessPanel: AccessPanel?
    private var lastError: WindowError?
    private var paused = false

    static func main() {
        let app = NSApplication.shared
        let delegate = MenuBarApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) {
            app.run()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "i<3"
        item.button?.font = .monospacedSystemFont(
            ofSize: NSFont.menuBarFont(ofSize: 0).pointSize,
            weight: .regular
        )
        item.menu = NSMenu()
        item.menu?.delegate = self
        statusItem = item
        preferences.refresh = { [weak self] in self?.registerShortcuts() }
        registerShortcuts()
        let onboardingKey = "didExplainAllAppAccess"
        if !UserDefaults.standard.bool(forKey: onboardingKey) {
            if !AccessibilityAccess.check() { showAccessHelp() }
            UserDefaults.standard.set(true, forKey: onboardingKey)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        shortcuts.unregister()
    }

    @objc private func toggleShortcuts() {
        paused.toggle()
        registerShortcuts()
    }

    @objc private func registerShortcuts() {
        if !paused && preferences.recording == nil {
            preferences.errors = shortcuts.register(preferences.commands)
        } else {
            shortcuts.unregister()
            preferences.errors = [:]
        }
        updateStatus()
    }

    private func perform(_ action: WindowAction) {
        guard AccessibilityAccess.check() else {
            showAccessHelp()
            return
        }
        guard let app = NSWorkspace.shared.frontmostApplication,
              app != .current || NSApp.keyWindow is SettingsWindow else {
            lastError = .unavailable
            updateStatus()
            NSSound.beep()
            return
        }
        do {
            manager.options = preferences.layout
            if let display = try manager.perform(action, for: app), preferences.feedback,
               let command = preferences.commands.first(where: { $0.action == action }) {
                overlay.show(command.title, on: display)
            }
            lastError = nil
            accessPanel?.dismiss()
        } catch {
            if error == .accessRequired && !AccessibilityAccess.check() {
                showAccessHelp()
                return
            }
            lastError = error
            NSSound.beep()
        }
        updateStatus()
    }

    private func updateStatus() {
        let failed = !preferences.errors.isEmpty || lastError != nil
        statusItem?.button?.title = failed ? "i<3 !" : (paused ? "i<3 Ⅱ" : "i<3")
    }

    @objc private func openSettings() {
        // Let the status menu finish returning focus to the previous app.
        DispatchQueue.main.async { [self] in
            // Only an explicit Settings request should take keyboard focus.
            NSApp.activate(ignoringOtherApps: true)
            settings.makeKeyAndOrderFront(nil)
        }
    }

    @objc private func runCommand(_ sender: NSMenuItem) {
        guard let action = sender.representedObject as? WindowAction else { return }
        perform(action)
    }

    @objc private func showAccessHelp() {
        if accessPanel == nil { accessPanel = AccessPanel() }
        accessPanel?.show()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let granted = AccessibilityAccess.check()
        if granted { accessPanel?.dismiss() }
        update(menu, errors: preferences.errors, needsAccess: !granted,
               error: lastError, paused: paused)
    }

    func update(
        _ menu: NSMenu, errors: [WindowAction: OSStatus], needsAccess: Bool,
        error: WindowError?, paused: Bool = false
    ) {
        menu.removeAllItems()
        func label(_ text: String) {
            menu.addItem(withTitle: text, action: nil, keyEquivalent: "")
        }
        if paused {
            label("Shortcuts paused. Menu actions are still available.")
        }
        for command in preferences.commands {
            guard let status = errors[command.action] else { continue }
            label(status == eventHotKeyExistsErr
                ? "\(command.symbol) is already in use"
                : "Couldn’t register \(command.symbol) (\(status))")
        }
        if !errors.isEmpty {
            menu.addItem(
                withTitle: "Retry Shortcuts", action: #selector(registerShortcuts), keyEquivalent: ""
            ).target = self
        }
        if needsAccess {
            label("Window actions require access to all apps.")
            menu.addItem(
                withTitle: "Request Access to All Apps…", action: #selector(showAccessHelp), keyEquivalent: ""
            ).target = self
        } else if error == .accessRequired {
            label("Access was denied on the last move. Try again.")
        } else if error == .unavailable {
            label("No focused window on a connected display.")
        } else if error == .cannotResize {
            label("Couldn’t move or resize the window.")
        }
        if !menu.items.isEmpty { menu.addItem(.separator()) }
        for command in preferences.commands {
            let item = menu.addItem(
                withTitle: "\(command.title)    \(command.symbol)",
                action: #selector(runCommand(_:)), keyEquivalent: ""
            )
            item.target = self
            item.representedObject = command.action
        }
        menu.addItem(.separator())
        menu.addItem(
            withTitle: paused ? "Enable Shortcuts" : "Pause Shortcuts",
            action: #selector(toggleShortcuts), keyEquivalent: ""
        ).target = self
        menu.addItem(
            withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ","
        ).target = self
        menu.addItem(
            withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""
        ).target = NSApplication.shared
    }
}
