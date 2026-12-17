import AppKit

@MainActor
final class ActionOverlay {
    private let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
    private let label = NSTextField(labelWithString: "")
    private var dismissal: Task<Void, Never>?

    init() {
        panel.level = .floating
        panel.ignoresMouseEvents = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.transient, .moveToActiveSpace, .ignoresCycle]
        let material = NSVisualEffectView()
        material.material = .hudWindow
        material.state = .active
        material.wantsLayer = true
        material.layer?.cornerRadius = 14
        material.layer?.masksToBounds = true
        label.font = .monospacedSystemFont(ofSize: 18, weight: .regular)
        material.addSubview(label)
        panel.contentView = material
    }

    func show(_ title: String, on display: Display) {
        guard let top = NSScreen.screens.first?.frame.maxY else { return }
        dismissal?.cancel()
        label.stringValue = title.lowercased()
        label.sizeToFit()
        label.setFrameOrigin(NSPoint(x: 22, y: 15))
        let width = label.frame.width + 44
        let height = label.frame.height + 30
        let frame = NSRect(x: display.visibleFrame.midX - width / 2,
                           y: top - display.visibleFrame.midY - height / 2, width: width, height: height)
        panel.setFrame(frame.integral, display: true)
        panel.orderFrontRegardless()
        dismissal = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(650)) } catch { return }
            self?.panel.orderOut(nil)
        }
    }
}
