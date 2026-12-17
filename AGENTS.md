# Working on ilt3

- Target Apple silicon and macOS 26 or later. Use Swift 6, AppKit for the
  menu bar and lifecycle, SwiftUI for settings, and Swift Testing.
- Keep layout calculations independent of AppKit and Accessibility calls.
  Test geometry with explicit inputs, including displays with negative origins.
- Prefer system frameworks. Explain the need for a new dependency or permission.
  Avoid private APIs, network access, and monitoring unrelated keystrokes.
- Run the affected tests and build the app before handing off changes.
  For UI and window interactions, report what was exercised on a Mac and
  what still needs manual verification.
- Keep local settings, signing credentials and personal paths out of Git.
