import CoreGraphics

enum WindowAction: Hashable, Codable {
    case layout(Layout)
    case move(Direction)
    case undo

    // Keep previously recorded shortcuts readable across the menu rename.
    private enum CodingKeys: String, CodingKey {
        case layout, move
        case undo = "snapBack"
    }
}

struct WindowHistory<Window: Hashable> {
    private var originals: [Window: WindowLocation] = [:]

    func placement(
        for action: WindowAction, window: Window, at current: WindowLocation,
        screens: [Display], options: LayoutOptions
    ) -> WindowLocation? {
        let destination: Display
        let target: CGRect?
        switch action {
        case .layout(let layout):
            destination = current.display
            target = options.region(layout, for: current.frame, in: destination.visibleFrame)
        case .move(let direction):
            guard let neighbor = current.display.neighbor(direction, among: screens) else { return nil }
            destination = neighbor
            target = current.transferred(to: neighbor, scaleSize: options.scaleOnTransfer)
        case .undo:
            return originals[window]?.restored(on: screens, fallback: current.display)
        }
        guard let target else { return nil }
        return WindowLocation(frame: target, display: destination)
    }

    mutating func record(_ action: WindowAction, window: Window, previous: WindowLocation) {
        if action == .undo {
            originals.removeValue(forKey: window)
        } else if originals[window] == nil {
            originals[window] = previous
        }
    }
}
