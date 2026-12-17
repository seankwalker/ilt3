import AppKit
import ApplicationServices

enum WindowError: Error {
    case accessRequired
    case unavailable
    case cannotResize
}

@MainActor
final class WindowManager {
    var options = LayoutOptions()
    private var history = WindowHistory<AXUIElement>()

    func perform(_ action: WindowAction, for app: NSRunningApplication) throws(WindowError) -> Display? {
        try perform(action, in: AXUIElementCreateApplication(app.processIdentifier))
    }

    @discardableResult
    func perform(_ action: WindowAction, in application: AXUIElement) throws(WindowError) -> Display? {
        let window = try FocusedWindow(application)
        let frame = try window.frame()
        let screens = NSScreen.screens
        guard let primaryTop = screens.first?.frame.maxY else { throw .unavailable }
        let displays = screens.compactMap { screen -> Display? in
            let key = NSDeviceDescriptionKey("NSScreenNumber")
            guard let number = screen.deviceDescription[key] as? NSNumber else { return nil }
            return Display(id: number.uint32Value, frame: screen.frame,
                           visibleFrame: screen.visibleFrame, primaryTop: primaryTop)
        }
        guard let display = Display.containing(frame, in: displays) else { throw .unavailable }
        let current = WindowLocation(frame: frame, display: display)
        guard let target = history.placement(
            for: action, window: window.element, at: current, screens: displays, options: options
        ) else { return nil }
        try window.apply(target)
        history.record(action, window: window.element, previous: current)
        return target.display
    }
}

private struct FocusedWindow {
    let element: AXUIElement

    init(_ application: AXUIElement) throws(WindowError) {
        var value: CFTypeRef?
        try check(AXUIElementCopyAttributeValue(application, kAXFocusedWindowAttribute as CFString, &value))
        guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { throw .unavailable }
        element = value as! AXUIElement
    }

    func frame() throws(WindowError) -> CGRect {
        var frame = CGRect.zero
        try read(kAXPositionAttribute, type: .cgPoint, into: &frame.origin)
        try read(kAXSizeAttribute, type: .cgSize, into: &frame.size)
        return frame
    }

    func apply(_ target: WindowLocation) throws(WindowError) {
        guard try isSettable(kAXPositionAttribute) else { throw .cannotResize }
        let resizable = try isSettable(kAXSizeAttribute)
        var size = target.frame.size
        if resizable {
            // Shrink wide windows before moving. Some apps constrain growth
            // at the old position, so request the final size again afterward.
            try set(kAXSizeAttribute, value: AXValueCreate(.cgSize, &size))
            try move(to: target.frame.origin)
            try set(kAXSizeAttribute, value: AXValueCreate(.cgSize, &size))
        }
        let actual = try frame()
        if !resizable || actual.size != target.frame.size {
            let centered = target.frame.placing(actual.size, within: target.display.visibleFrame)
            if actual.origin != centered.origin { try move(to: centered.origin) }
        } else if actual.origin != target.frame.origin {
            try move(to: target.frame.origin)
        }
    }

    private func move(to point: CGPoint) throws(WindowError) {
        var position = point
        try set(kAXPositionAttribute, value: AXValueCreate(.cgPoint, &position))
    }

    private func set(_ name: String, value: AXValue?) throws(WindowError) {
        guard let value else { throw .cannotResize }
        try check(AXUIElementSetAttributeValue(element, name as CFString, value), failure: .cannotResize)
    }

    private func read(
        _ name: String, type: AXValueType, into output: UnsafeMutableRawPointer
    ) throws(WindowError) {
        var value: CFTypeRef?
        try check(AXUIElementCopyAttributeValue(element, name as CFString, &value))
        guard let value, CFGetTypeID(value) == AXValueGetTypeID(),
              AXValueGetValue(value as! AXValue, type, output) else { throw .unavailable }
    }

    private func isSettable(_ name: String) throws(WindowError) -> Bool {
        var result = DarwinBoolean(false)
        try check(AXUIElementIsAttributeSettable(element, name as CFString, &result), failure: .cannotResize)
        return result.boolValue
    }
}

private func check(_ status: AXError, failure: WindowError = .unavailable) throws(WindowError) {
    if status == .apiDisabled { throw .accessRequired }
    if status != .success { throw failure }
}
