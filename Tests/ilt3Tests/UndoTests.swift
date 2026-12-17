import CoreGraphics
import Foundation
import Testing
@testable import ilt3

@Test func tracksEachWindowUntilItsOwnSuccessfulRestore() {
    let frame = CGRect(x: 0, y: 0, width: 1200, height: 800)
    let screen = Display(id: 1, frame: frame, visibleFrame: frame, primaryTop: 800)
    let a = WindowLocation(frame: CGRect(x: 150, y: 90, width: 700, height: 500), display: screen)
    let b = WindowLocation(frame: CGRect(x: 80, y: 100, width: 400, height: 300), display: screen)
    let dragged = WindowLocation(frame: CGRect(x: 200, y: 150, width: 600, height: 400), display: screen)
    var history = WindowHistory<String>()
    func original(_ window: String) -> CGRect? {
        history.placement(for: .undo, window: window, at: dragged,
                          screens: [screen], options: LayoutOptions())?.frame
    }
    #expect(original("A") == nil)
    #expect(history.placement(for: .move(.next), window: "A", at: a,
                              screens: [screen], options: LayoutOptions()) == nil)
    #expect(original("A") == nil)
    history.record(.layout(.left), window: "A", previous: a)
    history.record(.layout(.right), window: "A", previous: dragged)
    history.record(.layout(.maximize), window: "B", previous: b)
    #expect(original("A") == a.frame)
    #expect(original("B") == b.frame)
    // An attempted restore that failed must still be retryable.
    #expect(original("A") == a.frame)
    history.record(.undo, window: "A", previous: dragged)
    #expect(original("A") == nil)
    #expect(original("B") == b.frame)
    history.record(.layout(.center), window: "A", previous: dragged)
    #expect(original("A") == dragged.frame)
}

@Test func undoRetainsExistingShortcutSettings() throws {
    let legacy = Data(#"{"snapBack":{}}"#.utf8)
    #expect(try JSONDecoder().decode(WindowAction.self, from: legacy) == .undo)
    let command = try #require(Command.defaults.first(where: { $0.action == .undo }))
    #expect(command.title == "Undo")
    #expect(command.symbol == "⌃⌥⌘/")
}
