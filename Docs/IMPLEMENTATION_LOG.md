# Implementation log

## Milestone 0 — environment and backend decision

Inspected the empty workspace, installed Swift/Xcode, OS, hardware inventory, permissions and private framework symbols. Selected public view-local capture and simulator fallback; enhanced contact capture remains unavailable. See FEASIBILITY.md for exact observations.

## Milestone 1 — native fallback application

Implemented:
- SwiftPM executable and independent testable core, Swift 6 language mode, macOS 14 deployment target.
- Native settings window with eleven sections, menu-bar controls, introduction, permission diagnostics, local status and app layout resolver.
- Side-specific modifier requirements and combinations, event monitors, active-only recovery timer, 30-second safety lease, focus/sleep/session cancellation.
- Backend protocol, public AppKit contact adapter, explicit simulator and isolated enhanced-framework probe.
- One-contact state machine with contact identity checks, timestamps, invalid frame rejection, activation-before-touch, duplicate button protection, multi-touch cancellation and release cleanup.
- Left/right/bottom normalized zones, editable slider settings, button editing/reordering, 42 editable starter layouts.
- Direction-sensitive 64-point path normalization, three-sample training, sample consistency check, similarity conflict check, threshold and runner-up margin. Retraining preserves the original until replacement succeeds.
- Native non-activating overlay, pointer/bottom placement and immediate hide. AppKit haptic requests are best-effort.
- Keyboard/media/text/open-item/Shortcuts dispatch and capability-checked CoreAudio volume. Simulator defaults to no real execution.
- Atomic versioned JSON, validated layout interchange, diagnostics without private touch data.
- Original icon and icon asset catalog, MIT license, build/sign/notarization scripts.

Verification and remaining scope are recorded in QA.md and README.md. This milestone is a usable fallback foundation, not the full public-release acceptance milestone.

## Final verification

22 XCTest cases passed with zero failures. Release compilation and ad-hoc signature/Info.plist verification succeeded. The packaged app launched outside the agent sandbox and its process remained running. Native visual inspection was blocked by a desktop-tool runtime failure, so UI and physical hardware acceptance remain unverified. A final regression fix aligns custom button preview widths with hit-testing and rejects overlapping lift/new-finger frames.

## Milestone 2 — experimental built-in global reader

Added an isolated C reader, Swift stream adapter, hardware session gate, live layout routing, modifier rechecks, release cancellation, an action-free test switch and current-volume baseline. The available private symbols differ from the reference. The reader uses the observed running state for startup and teardown. The 28 automated tests passed. See [hardware evidence](GLOBAL.md) for the limits of the physical tests.
