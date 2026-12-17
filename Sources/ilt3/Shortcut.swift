import Carbon.HIToolbox

struct KeyBinding: Hashable, Codable {
    let code: UInt32
    let modifiers: UInt32

    init(_ code: Int, _ modifiers: Int) {
        self.code = UInt32(code)
        self.modifiers = UInt32(modifiers)
    }
}

struct Command {
    let action: WindowAction
    let title: String
    var binding: KeyBinding
    var symbol: String

    init(_ action: WindowAction, _ title: String, _ key: Int, _ modifiers: Int, _ symbol: String) {
        self.action = action
        self.title = title
        self.binding = KeyBinding(key, modifiers)
        self.symbol = symbol
    }

    static let defaults: [Command] = {
        let display = controlKey | optionKey
        let main = display | cmdKey
        let quarter = display | shiftKey
        return [
            Command(.layout(.left), "Left Half", kVK_LeftArrow, main, "⌃⌥⌘←"),
            Command(.layout(.right), "Right Half", kVK_RightArrow, main, "⌃⌥⌘→"),
            Command(.layout(.top), "Top Half", kVK_UpArrow, main, "⌃⌥⌘↑"),
            Command(.layout(.bottom), "Bottom Half", kVK_DownArrow, main, "⌃⌥⌘↓"),
            Command(.layout(.upperLeft), "Upper Left", kVK_LeftArrow, quarter, "⌃⌥⇧←"),
            Command(.layout(.upperRight), "Upper Right", kVK_UpArrow, quarter, "⌃⌥⇧↑"),
            Command(.layout(.lowerLeft), "Lower Left", kVK_DownArrow, quarter, "⌃⌥⇧↓"),
            Command(.layout(.lowerRight), "Lower Right", kVK_RightArrow, quarter, "⌃⌥⇧→"),
            Command(.layout(.maximize), "Maximize", kVK_ANSI_M, main, "⌃⌥⌘M"),
            Command(.layout(.center), "Center", kVK_ANSI_C, main, "⌃⌥⌘C"),
            Command(.move(.previous), "Previous Display", kVK_LeftArrow, display, "⌃⌥←"),
            Command(.move(.next), "Next Display", kVK_RightArrow, display, "⌃⌥→"),
            Command(.undo, "Undo", kVK_ANSI_Slash, main, "⌃⌥⌘/"),
        ]
    }()
}

@MainActor
final class Shortcuts {
    private static let signature: OSType = 0x696C7433 // ilt3
    private var handler: EventHandlerRef?
    private var keys: [EventHotKeyRef] = []
    private var actions: [UInt32: WindowAction] = [:]
    private var nextID: UInt32 = 1
    private let perform: (WindowAction) -> Void

    init(perform: @escaping (WindowAction) -> Void) {
        self.perform = perform
    }

    func register(_ commands: [Command]) -> [WindowAction: OSStatus] {
        unregister()
        let target = GetApplicationEventTarget()
        var type = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)
        )
        let status = InstallEventHandler(target, { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            let result = GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &id
            )
            guard result == noErr, id.signature == Shortcuts.signature else {
                return OSStatus(eventNotHandledErr)
            }
            // Carbon dispatches application events on the main thread.
            return MainActor.assumeIsolated {
                let owner = Unmanaged<Shortcuts>.fromOpaque(context).takeUnretainedValue()
                guard let action = owner.actions[id.id] else { return OSStatus(eventNotHandledErr) }
                owner.perform(action)
                return noErr
            }
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)

        var errors: [WindowAction: OSStatus] = [:]
        for command in commands {
            guard status == noErr else {
                errors[command.action] = status
                continue
            }
            var key: EventHotKeyRef?
            let id = nextID
            nextID &+= 1
            let result = RegisterEventHotKey(
                command.binding.code, command.binding.modifiers,
                EventHotKeyID(signature: Self.signature, id: id), target,
                OptionBits(kEventHotKeyExclusive), &key
            )
            if result == noErr, let key {
                keys.append(key)
                actions[id] = command.action
            } else {
                errors[command.action] = result
            }
        }
        return errors
    }

    func unregister() {
        for key in keys { UnregisterEventHotKey(key) }
        if let handler { RemoveEventHandler(handler) }
        keys.removeAll()
        actions.removeAll()
        handler = nil
    }

    isolated deinit { unregister() }
}
