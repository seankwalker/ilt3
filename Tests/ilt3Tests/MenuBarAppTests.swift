import AppKit
import Carbon.HIToolbox
import Testing
@testable import ilt3

@Test @MainActor
func menuOffersQuitAndExplainsConflicts() throws {
    let app = MenuBarApp()
    let menu = NSMenu()
    app.update(menu, errors: [.layout(.left): OSStatus(eventHotKeyExistsErr)], needsAccess: false, error: nil)
    #expect(menu.items.first?.title.contains("already in use") == true)
    let retry = try #require(menu.item(withTitle: "Retry Shortcuts"))
    #expect(retry.target === app)
    #expect(app.responds(to: retry.action))
    let quit = try #require(menu.items.last)
    #expect(quit.title == "Quit")
    #expect(quit.action == #selector(NSApplication.terminate(_:)))
    #expect(quit.target === NSApplication.shared)
}

@Test @MainActor
func menuOffersOnlyAllAppAccess() throws {
    let app = MenuBarApp()
    let menu = NSMenu()
    app.update(menu, errors: [:], needsAccess: true, error: .accessRequired)
    let request = try #require(menu.item(withTitle: "Request Access to All Apps…"))
    #expect(request.target === app)
    #expect(app.responds(to: request.action))
    #expect(request.representedObject == nil)
    app.update(menu, errors: [:], needsAccess: false, error: nil)
    #expect(menu.item(withTitle: "Request Access to All Apps…") == nil)
    #expect(menu.items.compactMap { $0.representedObject as? WindowAction } == Command.defaults.map(\.action))
}

@Test @MainActor
func menuShowsWindowErrorsAfterAccessIsGranted() {
    let app = MenuBarApp()
    let menu = NSMenu()
    app.update(menu, errors: [:], needsAccess: true, error: nil)
    #expect(menu.item(withTitle: "Request Access to All Apps…") != nil)
    app.update(menu, errors: [:], needsAccess: false, error: .cannotResize)
    #expect(menu.item(withTitle: "Request Access to All Apps…") == nil)
    #expect(menu.item(withTitle: "Couldn’t move or resize the window.") != nil)
}

@Test @MainActor
func pausedMenuStillOffersActionsAndSettings() throws {
    let app = MenuBarApp()
    let menu = NSMenu()
    app.update(menu, errors: [:], needsAccess: false, error: nil, paused: true)
    for title in ["Enable Shortcuts", "Settings…"] {
        let item = try #require(menu.item(withTitle: title))
        #expect(item.target === app)
        #expect(app.responds(to: item.action))
    }
    #expect(menu.items.compactMap { $0.representedObject as? WindowAction }.count == 13)
    app.update(menu, errors: [:], needsAccess: false, error: nil)
    #expect(menu.item(withTitle: "Pause Shortcuts") != nil)
    #expect(menu.item(withTitle: "Enable Shortcuts") == nil)
}
