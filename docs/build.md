# Build and run i<3

The app runs on Apple silicon with macOS 26 or later. Build with Xcode
27.3 or later to distinguish all-app access from partial grants.

Quit any previous copy of i<3 before rebuilding. At launch, i<3 registers
its [shortcuts](../README.md) exclusively. Disable matching shortcuts in
other utilities first. A conflict can prevent another utility from
receiving a shortcut even if macOS reports no error.

Choose **Pause Shortcuts** to release the keys while keeping menu actions
available. Choose **Enable Shortcuts** to register them again.

From the repository root, run

```sh
swift test
./scripts/build-app.sh
open 'build/i<3.app'
```

The script builds an arm64 release bundle, signs it ad hoc, and verifies
the signature. It accepts an output directory as its first argument.
To quit and release the shortcuts, select **Quit** from the `i<3` menu.

## Try the shortcuts

1. Focus a disposable, resizable window in another app. Open the `i<3`
   menu. If the shortcut is in use, pause the other utility and select
   **Retry Shortcuts**.
2. If access is missing, i<3 explains the permission on first launch.
   Press **⌃⌥⌘←** or choose **Request Access to All Apps…** to show
   that explanation again. Review [window access](#window-access)
   before selecting **Open System Settings…**.
3. Refocus the test window and press **⌃⌥⌘←** again. It should fill the
   left half of the available desktop and keep keyboard focus. A second
   window should stay put. Declining access leaves both windows alone.
4. Press **⌃⌥⌘→**, move a second window, then refocus the first and
   choose **Undo** or press **⌃⌥⌘/**. Check that the first window returns to
   its starting frame while the second stays put.
5. After rebuilding, check the menu again. macOS may require a fresh
   grant for a changed ad hoc signature.

## Window access

i<3 requires access to all apps before it will move any window.
It checks again on each action. A partial grant leaves all window
actions disabled, including actions on individually approved apps.
Settings and Quit remain available. Granting access never replays a move.

i<3 uses the Accessibility API to read and change the focused window's
frame. The system permission also allows much broader control of your
Mac and access to your data. Review [Apple’s explanation of the
permission](https://support.apple.com/en-us/149699) before deciding.

On macOS 27.3 or later, open **Privacy & Security → System & App
Protection Override**. Select i<3 or add the running copy with **+**.
Review the full-access option. On earlier systems, review the request
to control your Mac in Privacy & Security.

## Settings

Open **Settings…** from the menu bar. Changes take effect immediately.

- **General** controls the brief action label and launch at login. Enable
  login only after installing the app where you intend to keep it.
  If macOS requests approval, follow the link to Login Items.
  Ad hoc builds can have different signing hashes. Before switching builds,
  turn off launch at login in the registered copy. If macOS reports
  “Operation not permitted”, remove the old i<3 entry from **System Settings
  → General → Login Items & Extensions → Open at Login**, then enable
  launch at login in the copy you want to keep.
- **Shortcuts** lets you click a binding and press a new combination
  with Control, Option or Command. Press Escape to cancel. While
  recording, global shortcuts are suspended. If another app owns the
  combination, release it there or pick a different one.
- **Layout** controls left and top percentages, outer margins, gaps,
  center size and scaling between displays. Dimensions are in desktop
  points. Each partition gets its share of the space left after gaps.
  A window that enforces a minimum size may extend outside the requested
  region.

Shortcuts and Layout each have a reset button. Neither changes the
login setting or macOS permissions.

## Install locally (optional)

After building, copy `build/i<3.app` to Applications with Finder. Open the
copy from Applications. To uninstall, turn off launch at login,
quit i<3 and move the installed copy to the Trash. Remove unneeded grants
in Privacy & Security under the same category used to grant access.

See the [Mac verification checklist](verification.md) for upgrade,
compatibility and troubleshooting checks.
