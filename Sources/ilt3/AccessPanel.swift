import AppKit
import SwiftUI

@MainActor
final class AccessPanel {
    private let panel: NSPanel

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.titled, .closable, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.title = "i<3 Window Access"
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.moveToActiveSpace, .transient, .ignoresCycle]
    }

    func show() {
        if !panel.isVisible {
            let view = NSHostingView(rootView: AccessHelp(
                openSettings: { [weak self] in self?.openSettings() },
                dismiss: { [weak self] in self?.dismiss() }
            ))
            panel.contentView = view
            panel.setContentSize(view.fittingSize)
            panel.center()
        }
        panel.orderFrontRegardless()
    }

    private func openSettings() {
        _ = AccessibilityAccess.check(prompt: true)
        if AccessibilityAccess.openSettings() { dismiss() }
    }

    func dismiss() {
        panel.orderOut(nil)
    }
}

private struct AccessHelp: View {
    let openSettings: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Move and resize windows across apps").font(.title3.bold())
            Text("i<3 needs access to all apps so you can use the same shortcuts everywhere.")
            Text("macOS grants broader control than i<3 uses. When you ask, i<3 checks and adjusts the active window’s size and position. It doesn’t read window contents or send data off your Mac.")
            if #available(macOS 27.3, *) {
                Text("In Privacy & Security → System & App Protection Override, select i<3 or add it with +, then review the full-access option.")
            } else {
                Text("In Privacy & Security, review the request to allow i<3 to control your Mac.")
            }
            HStack {
                Spacer()
                Button("Not Now", action: dismiss)
                Button("Open System Settings…", action: openSettings)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(22)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}
