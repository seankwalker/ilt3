import AppKit
import Carbon.HIToolbox
import Testing
@testable import ilt3

@MainActor
private func withPreferences(_ test: (Preferences, UserDefaults) throws -> Void) throws {
    let name = "ilt3Tests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    try test(Preferences(defaults: defaults), defaults)
}

@Test @MainActor
func commandWRecordsOnlyDuringShortcutCapture() throws {
    try withPreferences { preferences, _ in
        _ = NSApplication.shared
        let window = SettingsWindow(preferences: preferences)
        let event = try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0,
            windowNumber: window.windowNumber, context: nil, characters: "w",
            charactersIgnoringModifiers: "w", isARepeat: false, keyCode: UInt16(kVK_ANSI_W)
        ))
        preferences.beginRecording(.undo)
        #expect(window.performKeyEquivalent(with: event))
        #expect(preferences.commands.first { $0.action == .undo }?.symbol == "⌘W")
        #expect(preferences.recording == nil)
        #expect(window.performKeyEquivalent(with: event))
    }
}

@Test @MainActor
func persistsIndependentSettingsAndRestoresDefaultShortcuts() throws {
    try withPreferences { preferences, defaults in
        let recorded = try #require(RecordedShortcut(
            code: UInt16(kVK_ANSI_K), flags: [.control, .option, .command], characters: "k"
        ))
        preferences.feedback = true
        preferences.layout.leftMargin = 23
        preferences.layout.scaleOnTransfer = false
        preferences.layout.centerSize = .fixed(CGSize(width: 1135, height: 691))
        preferences.beginRecording(.layout(.left))
        preferences.accept(recorded)

        let loaded = Preferences(defaults: defaults)
        #expect(loaded.commands.first?.symbol == "⌃⌥⌘K")
        #expect(loaded.commands.first?.binding == recorded.binding)
        #expect(loaded.layout == preferences.layout)
        #expect(loaded.feedback)
        loaded.resetShortcuts()
        let reset = Preferences(defaults: defaults)
        #expect(reset.commands.map(\.binding) == Command.defaults.map(\.binding))
        #expect(reset.layout.leftMargin == 23)
        #expect(reset.feedback)
    }
}

@Test @MainActor
func rejectsUnmodifiedAndDuplicateKeysAndCanCancel() throws {
    try withPreferences { preferences, _ in
        #expect(RecordedShortcut(code: 0, flags: [.shift], characters: "a") == nil)
        let left = RecordedShortcut(code: UInt16(kVK_LeftArrow), flags: [.option, .control, .command],
                                    characters: nil)
        preferences.beginRecording(.layout(.right))
        preferences.accept(nil)
        #expect(preferences.message != nil)
        preferences.accept(left)
        #expect(preferences.message?.contains("Left Half") == true)
        #expect(preferences.recording == .layout(.right))
        preferences.cancelRecording()
        #expect(preferences.recording == nil)
        #expect(preferences.commands.map(\.binding) == Command.defaults.map(\.binding))
    }
}

@Test @MainActor
func externalConflictRestoresLastWorkingBinding() throws {
    try withPreferences { preferences, defaults in
        let shortcut = try #require(RecordedShortcut(
            code: UInt16(kVK_ANSI_K), flags: [.control], characters: "k"
        ))
        preferences.refresh = { [weak preferences] in
            guard let preferences else { return }
            preferences.errors = preferences.commands.first?.binding == shortcut.binding
                ? [.layout(.left): OSStatus(eventHotKeyExistsErr)] : [:]
        }
        preferences.beginRecording(.layout(.left))
        preferences.accept(shortcut)
        #expect(preferences.message?.contains("restored") == true)
        #expect(preferences.errors.isEmpty)
        #expect(Preferences(defaults: defaults).commands.first?.binding == Command.defaults.first?.binding)
    }
}
