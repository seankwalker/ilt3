# Mac verification checklist

Use disposable windows and save any open work. Follow the
[build instructions](build.md) first. Record the Git revision, macOS
version, display arrangement and visible frames in points. For failures,
record the triggering action, actual frame, expected frame, and which
window had keyboard focus before and after.

## Launch and permissions

- [ ] Launch the signed bundle. Check the menu bar title and absence of
      a Dock icon. Launching alone should never prompt for access.
- [ ] Choose **Pause Shortcuts**. Confirm the pause indicator appears,
      shortcuts stop working and menu actions still work. Choose
      **Enable Shortcuts** and verify the shortcuts work again.
- [ ] With no access, check that onboarding explains all-app access.
      Dismiss it and try both a shortcut and a menu action. Each should
      show the same explanation without moving a window. Confirm the
      settings link opens the correct pane.
- [ ] With a partial grant, test both a selected and an unselected app.
      Neither should move. With full access, verify both can move, then
      revoke access and verify the next action stops immediately.
- [ ] Quit i<3, rebuild at the same path, and check shortcut ownership,
      settings, permission status and actual movement again. Repeat with
      a changed executable. Note any need to grant access again.

## Movement

- [ ] Repeat with a test window in Finder, Chrome, Rex, Codex, Slack,
      Obsidian and System Settings as access permits. Try the menu and
      the keyboard. After moving a text editor, typing should still
      reach the same editor.
- [ ] Exercise every [default shortcut](../README.md). Confirm that
      maximize stays on the current desktop and that the Dock and menu
      bar stay clear. Test the Dock on the left, right and bottom.
- [ ] Move A left then right, move B, then restore A. Check that B
      stays put. Restore B. Repeat after manually dragging A. Record
      the original, intermediate and final frames.
- [ ] Try a fixed-size dialog, a minimum-size window, a sheet, an app
      with no windows, and a window that closes during a move. Check
      that the next action still works and no unrelated window moves.
- [ ] On displays with different scales, move a window both ways and
      around the full cycle. Try a display above or left of the primary.
      Verify proportional size and then preserved size. Disconnect the
      original screen before Undo. The window should remain reachable.
- [ ] Repeat after sleep and wake, after changing the primary display,
      and with a single screen. Previous and Next should do nothing on
      one display and leave the Undo frame intact.

## Preferences and daily use

- [ ] Record a shortcut, try a duplicate and an external conflict,
      cancel a recording and reset defaults. Confirm old bindings release.
- [ ] Change margins, partitions, gaps, all three center modes and display
      scaling. Relaunch and check both the fields and resulting frames.
- [ ] Enable visual feedback and press two shortcuts quickly. Only the
      latest label should remain briefly, without taking focus or clicks.
- [ ] If opting into login, use the installed copy. Check after login,
      then disable and verify removal from Login Items.
- [ ] Measure idle CPU and resident memory over the same interval before
      and after repeated use. Record shortcut-to-frame latency separately
      from layout or event-handler timings.
- [ ] Use i<3 as the only window manager for a workday and then a full
      week. Record any actions that require switching to another utility.
