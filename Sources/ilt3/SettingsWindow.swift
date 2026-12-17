import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI

@MainActor
final class SettingsWindow: NSWindow {
    private let preferences: Preferences

    init(preferences: Preferences) {
        self.preferences = preferences
        super.init(contentRect: NSRect(x: 0, y: 0, width: 520, height: 580),
                   styleMask: [.titled, .closable], backing: .buffered, defer: false)
        title = "i<3 settings"
        isReleasedWhenClosed = false
        contentView = NSHostingView(rootView: SettingsView(title: title, preferences: preferences))
        center()
    }

    override func resignKey() {
        preferences.cancelRecording()
        super.resignKey()
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if preferences.recording != nil, event.type == .keyDown {
            record(event)
            return true
        }
        if event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command,
           event.charactersIgnoringModifiers?.lowercased() == "w" {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    // AppKit can route command shortcuts through performKeyEquivalent first.
    private func record(_ event: NSEvent) {
        guard !event.isARepeat else { return }
        if event.keyCode == kVK_Escape {
            preferences.cancelRecording()
        } else {
            preferences.accept(RecordedShortcut(
                code: event.keyCode, flags: event.modifierFlags,
                characters: event.characters(byApplyingModifiers: [])
            ))
        }
    }

    override func sendEvent(_ event: NSEvent) {
        if preferences.recording != nil {
            switch event.type {
            case .keyDown:
                record(event)
                return
            case .leftMouseDown, .rightMouseDown: preferences.cancelRecording()
            default: break
            }
        }
        super.sendEvent(event)
    }
}

private struct SettingsView: View {
    let title: String
    @Bindable var preferences: Preferences

    var body: some View {
        TabView {
            GeneralSettings(preferences: preferences)
                .tabItem { Label("General", systemImage: "gearshape") }
            ShortcutSettings(preferences: preferences)
                .tabItem { Label("Shortcuts", systemImage: "keyboard") }
            LayoutSettings(options: $preferences.layout)
                .tabItem { Label("Layout", systemImage: "rectangle.split.2x2") }
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Text(title)
                    .font(.system(.body, design: .monospaced))
                    .padding(.leading, 12)
                    .padding(.trailing, 54)
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .frame(width: 520, height: 580)
    }
}

private struct GeneralSettings: View {
    @Bindable var preferences: Preferences
    @State private var status = SMAppService.mainApp.status
    @State private var loginError: String?

    var body: some View {
        Form {
            Section("Startup") {
                Toggle("Launch at login", isOn: Binding(
                    get: { status == .enabled || status == .requiresApproval },
                    set: setLogin
                ))
                if status == .requiresApproval {
                    Button("Approve in Login Items…") { SMAppService.openSystemSettingsLoginItems() }
                }
                if let loginError {
                    Text(loginError).foregroundStyle(.secondary)
                    if status != .requiresApproval {
                        Button("Open Login Items…") { SMAppService.openSystemSettingsLoginItems() }
                    }
                }
            }
            Section("Feedback") {
                Toggle("Show the action name after moving a window", isOn: $preferences.feedback)
            }
            Section("Window access") {
                Text("To move and resize windows, i<3 needs access to all apps.")
                Button("Open System Settings…") { AccessibilityAccess.openSettings() }
            }
        }
        .formStyle(.grouped)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            let current = SMAppService.mainApp.status
            if current != status { loginError = nil }
            status = current
        }
    }

    private func setLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch let error as POSIXError where error.code == .EPERM {
            loginError = "macOS couldn’t update this login item. If an older copy of i<3 is in Open at Login, remove it there and try again."
        } catch {
            loginError = error.localizedDescription
        }
        status = SMAppService.mainApp.status
    }
}

private struct ShortcutSettings: View {
    @Bindable var preferences: Preferences

    var body: some View {
        ViewThatFits(in: .vertical) {
            contents.fixedSize(horizontal: false, vertical: true)
            ScrollView { contents }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onDisappear { preferences.cancelRecording() }
    }

    private var contents: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(spacing: 0) {
                let commands = preferences.commands
                ForEach(commands, id: \.action) { command in
                    if command.action != commands.first?.action { Divider() }
                    shortcutRow(command)
                        .padding(.vertical, 5)
                }
            }
            Text(preferences.message ?? (preferences.recording == nil
                ? "Click a shortcut to change it."
                : "Shortcuts paused. Press Escape to cancel."))
                .font(.callout)
                .foregroundStyle(.secondary)
            HStack {
                Button("Restore Default Shortcuts") { preferences.resetShortcuts() }
                Spacer()
                if !preferences.errors.isEmpty {
                    Button("Retry Shortcuts") { preferences.refresh() }
                }
            }
        }
        .padding(20)
    }

    private func shortcutRow(_ command: Command) -> some View {
        HStack {
            Text(command.title)
            Spacer()
            if preferences.errors[command.action] != nil {
                Label("Unavailable", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
            Button {
                preferences.beginRecording(command.action)
            } label: {
                Text(preferences.recording == command.action ? "Press keys…" : command.symbol)
                    .frame(minWidth: 100)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Change shortcut for \(command.title)")
            .accessibilityValue(command.symbol)
        }
    }
}

enum PercentageSlider {
    static func fraction(_ input: CGFloat, snapToHalf: Bool) -> CGFloat {
        let percent = (input * 100).rounded()
        return snapToHalf && (48...52).contains(percent) ? 0.5 : percent / 100
    }
}

private struct LayoutSettings: View {
    @Binding var options: LayoutOptions
    private enum Mode: String, CaseIterable { case relative = "Percentage", fixed = "Points", preserve = "Keep size" }

    private var mode: Binding<Mode> {
        Binding(get: {
            switch options.centerSize {
            case .relative: .relative
            case .fixed: .fixed
            case .preserve: .preserve
            }
        }, set: { value in
            switch value {
            case .relative: options.centerSize = LayoutOptions().centerSize
            case .fixed: options.centerSize = .fixed(CGSize(width: 1000, height: 700))
            case .preserve: options.centerSize = .preserve
            }
        })
    }

    var body: some View {
        Form {
            Section("Partitions") {
                percentage("Left width", $options.leftFraction, partition: true)
                percentage("Top height", $options.topFraction, partition: true)
            }
            Section("Outer margins and gaps in points") {
                points("Left", $options.leftMargin)
                points("Right", $options.rightMargin)
                points("Top", $options.topMargin)
                points("Bottom", $options.bottomMargin)
                points("Horizontal gap", $options.horizontalGap)
                points("Vertical gap", $options.verticalGap)
            }
            Section("Center") {
                Picker("Size", selection: mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                switch options.centerSize {
                case .relative:
                    percentage("Width", dimension(\.width))
                    percentage("Height", dimension(\.height))
                case .fixed:
                    points("Width", dimension(\.width), range: 1...16384)
                    points("Height", dimension(\.height), range: 1...16384)
                case .preserve: EmptyView()
                }
            }
            Toggle("Scale windows when moving between displays", isOn: $options.scaleOnTransfer)
            Button("Restore Default Layout") { options = LayoutOptions() }
        }
        .formStyle(.grouped)
    }

    private func dimension(_ axis: WritableKeyPath<CGSize, CGFloat>) -> Binding<CGFloat> {
        Binding(get: {
            switch options.centerSize {
            case .relative(let size), .fixed(let size): size[keyPath: axis]
            case .preserve: 0
            }
        }, set: { value in
            switch options.centerSize {
            case .relative(var size):
                size[keyPath: axis] = value
                options.centerSize = .relative(size)
            case .fixed(var size):
                size[keyPath: axis] = value
                options.centerSize = .fixed(size)
            case .preserve: break
            }
        })
    }

    private func percentage(_ name: String, _ value: Binding<CGFloat>, partition: Bool = false) -> some View {
        let slider = Binding(get: { value.wrappedValue }, set: { input in
            let event = NSApp.currentEvent
            let dragging = event?.type == .leftMouseDragged || event?.type == .leftMouseDown
            let snap = partition && dragging && event?.modifierFlags.contains(.option) == false
            value.wrappedValue = PercentageSlider.fraction(input, snapToHalf: snap)
        })
        return HStack {
            Text(name)
            Spacer()
            Slider(value: slider, in: 0.01...(partition ? 0.99 : 1))
                .frame(width: 200)
                .help(partition ? "Hold Option while dragging to adjust without snapping to 50%." : name)
                .accessibilityLabel(name)
                .accessibilityValue("\(Int((value.wrappedValue * 100).rounded()))%")
                .accessibilityAdjustableAction { direction in
                    let delta: CGFloat = direction == .increment ? 0.01 : -0.01
                    let next = min(partition ? 0.99 : 1, max(0.01, value.wrappedValue + delta))
                    value.wrappedValue = PercentageSlider.fraction(next, snapToHalf: false)
                }
            Text("\(Int((value.wrappedValue * 100).rounded()))%").monospacedDigit().frame(width: 50)
        }
    }

    private func points(_ name: String, _ value: Binding<CGFloat>,
                        range: ClosedRange<CGFloat> = 0...500) -> some View {
        HStack {
            Text(name)
            Spacer()
            TextField(name, value: Binding(
                get: { Int(value.wrappedValue) },
                set: { value.wrappedValue = min(range.upperBound, max(range.lowerBound, CGFloat($0))) }
            ), format: .number.grouping(.never))
            .labelsHidden().multilineTextAlignment(.trailing).frame(width: 75)
            Stepper(name, value: value, in: range, step: 1).labelsHidden()
        }
    }
}
