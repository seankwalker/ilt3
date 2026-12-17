import ApplicationServices
import Foundation
import Testing
@testable import ilt3

@Test @MainActor
func partialTrustNeverEnablesWindowActions() {
    if #available(macOS 27.3, *) {
        for prompt in [false, true] {
            let granted = AccessibilityAccess.check(prompt: prompt) { options in
                let target = (options as NSDictionary)[kAXTrustedCheckOptionTargetBundleIdentifier as String] as? String
                // Model a user who has approved one app. A plain check would pass.
                return target != (kAXTrustedCheckTargetAllApplications as String)
            }
            #expect(!granted)
        }
    }
}

@Test @MainActor
func checksTrustAgainAfterGrantAndRevocation() {
    var allowed = false
    let query: (CFDictionary) -> Bool = { _ in allowed }
    #expect(!AccessibilityAccess.check(query: query))
    allowed = true
    #expect(AccessibilityAccess.check(query: query))
    allowed = false
    #expect(!AccessibilityAccess.check(query: query))
}
