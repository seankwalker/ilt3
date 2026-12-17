import AppKit
import Carbon.HIToolbox
import Observation

struct RecordedShortcut: Codable, Equatable {
    let binding: KeyBinding
    let symbol: String

    init?(code: UInt16, flags: NSEvent.ModifierFlags, characters: String?) {
        guard !flags.intersection([.control, .option, .command]).isEmpty else { return nil }
        var modifiers = 0
        var label = ""
        for (flag, carbon, glyph): (NSEvent.ModifierFlags, Int, String) in [
            (.control, controlKey, "⌃"), (.option, optionKey, "⌥"),
            (.shift, shiftKey, "⇧"), (.command, cmdKey, "⌘"),
        ] where flags.contains(flag) {
            modifiers |= carbon
            label += glyph
        }
        let special = [
            kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
            kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫",
        ]
        if let glyph = special[Int(code)] {
            label += glyph
        } else if let characters, characters.count == 1,
                  characters.unicodeScalars.allSatisfy({ $0.properties.generalCategory != .privateUse
                      && !CharacterSet.controlCharacters.contains($0) }) {
            label += characters.uppercased()
        } else {
            return nil
        }
        binding = KeyBinding(Int(code), modifiers)
        symbol = label
    }
}

@MainActor @Observable
final class Preferences {
    private let defaults: UserDefaults
    private static let key = "preferences.v1"

    private struct Values: Codable {
        var layout = LayoutOptions()
        var feedback = false
        var shortcuts: [WindowAction: RecordedShortcut] = [:]
    }

    private var values: Values {
        didSet {
            if let data = try? JSONEncoder().encode(values) { defaults.set(data, forKey: Self.key) }
        }
    }

    var layout: LayoutOptions {
        get { values.layout }
        set { values.layout = newValue }
    }
    var feedback: Bool {
        get { values.feedback }
        set { values.feedback = newValue }
    }

    var recording: WindowAction?
    var message: String?
    var errors: [WindowAction: OSStatus] = [:]
    @ObservationIgnored var refresh: () -> Void = {}

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        values = defaults.data(forKey: Self.key).flatMap {
            try? JSONDecoder().decode(Values.self, from: $0)
        } ?? Values()
    }

    var commands: [Command] {
        Command.defaults.map { command in
            guard let custom = values.shortcuts[command.action] else { return command }
            var modified = command
            modified.binding = custom.binding
            modified.symbol = custom.symbol
            return modified
        }
    }

    func beginRecording(_ action: WindowAction) {
        message = nil
        recording = action
        refresh()
    }

    func cancelRecording() {
        guard recording != nil else { return }
        recording = nil
        message = nil
        refresh()
    }

    func accept(_ shortcut: RecordedShortcut?) {
        guard let action = recording else { return }
        guard let shortcut else {
            message = "Use Control, Option or Command with a letter, number or arrow key."
            return
        }
        if let duplicate = commands.first(where: { $0.action != action && $0.binding == shortcut.binding }) {
            message = "\(shortcut.symbol) is assigned to \(duplicate.title). Choose another shortcut."
            return
        }

        let previous = values.shortcuts[action]
        values.shortcuts[action] = shortcut
        cancelRecording()
        if errors[action] != nil {
            values.shortcuts[action] = previous
            refresh()
            message = "Couldn’t register \(shortcut.symbol). The previous shortcut was restored."
        }
    }

    func resetShortcuts() {
        recording = nil
        message = nil
        values.shortcuts = [:]
        refresh()
    }
}
