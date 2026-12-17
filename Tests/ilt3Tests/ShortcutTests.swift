import Carbon.HIToolbox
import Testing
@testable import ilt3

@Test func defaultShortcutsAreUniqueAndCoverEveryAction() {
    let commands = Command.defaults
    let actions = Layout.allCases.map { WindowAction.layout($0) } + [.move(.next), .move(.previous), .undo]
    #expect(commands.count == actions.count)
    #expect(Set(commands.map(\.binding)).count == commands.count)
    #expect(Set(commands.map(\.action)) == Set(actions))
    let quarter = controlKey | optionKey | shiftKey
    let mappings = Dictionary(uniqueKeysWithValues: commands.map { ($0.binding, $0.action) })
    #expect(mappings[KeyBinding(kVK_UpArrow, quarter)] == .layout(.upperRight))
    #expect(mappings[KeyBinding(kVK_RightArrow, quarter)] == .layout(.lowerRight))
    #expect(mappings[KeyBinding(kVK_LeftArrow, quarter)] == .layout(.upperLeft))
    #expect(mappings[KeyBinding(kVK_DownArrow, quarter)] == .layout(.lowerLeft))
    #expect(mappings[KeyBinding(kVK_ANSI_Slash, controlKey | optionKey | cmdKey)] == .undo)
}
