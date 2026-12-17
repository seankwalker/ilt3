@preconcurrency import ApplicationServices
import AppKit

@MainActor
enum AccessibilityAccess {
    @discardableResult
    static func openSettings() -> Bool {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return false
        }
        return NSWorkspace.shared.open(url)
    }

    static func check(
        prompt: Bool = false,
        query: (CFDictionary) -> Bool = { AXIsProcessTrustedWithOptions($0) }
    ) -> Bool {
        var options: [String: Any] = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt
        ]
        // On 27.3 a plain trust check can succeed for a single permitted app.
        if #available(macOS 27.3, *) {
            options[kAXTrustedCheckOptionTargetBundleIdentifier as String] =
                kAXTrustedCheckTargetAllApplications as String
        }
        return query(options as CFDictionary)
    }
}
