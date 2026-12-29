> Historical record of the first milestone. See [global input testing](GLOBAL.md) for the current backend and release status.

# QA and release status

## Executed on 2026-12-29

- Environment/private-framework presence probe: succeeded. Framework loaded; four symbols resolved. No contact callback was invoked.
- Swift 6 Debug compilation: succeeded.
- Core XCTest suite: **22 tests passed, 0 failures**. Covers side-specific modifiers/combinations, zones/widths, slider behavior, single dispatch, release, modifier-before-contact, multi-touch, missing contacts, overlapping lift/new-finger frames, malformed frames, normalization, direction, recognition threshold/margin, end-only recognition, taps, layout resolution, all 42 templates, import/export/schema rejection, atomic persistence and preservation after invalid save.
- Release compilation: succeeded outside the agent sandbox. The first sandboxed attempt failed during Xcode dSYM generation, not compilation.
- App assembly, Info.plist validation and ad-hoc `codesign --verify --strict`: succeeded.
- LaunchServices launch outside the agent sandbox: succeeded. Process check confirmed the packaged Trajecta process remained running several minutes later.
- A direct launch inside the agent sandbox aborted during AppKit/LaunchServices application registration. It is not counted as a successful runtime check. The subsequent normal launch remained running.
- Native visual inspection: **not completed**. The desktop tool timed out with an expired runtime continuation before returning any UI state. No screenshot or interactive UI acceptance claim is made.
- Real action dispatch: not executed, because required permissions were absent in the probe and no physical interaction test occurred. Preview engine action outputs are tested; actual macOS effects are not.

## Manual acceptance checklist — all pending unless stated above

- [ ] Native window/sidebar rendering, keyboard navigation, VoiceOver, contrast, light/dark appearance
- [ ] Menu-bar clicks, pause/resume, settings reopening and termination
- [ ] Built-in MacBook trackpad contact stream
- [ ] Apple Magic Trackpad
- [ ] Left/right/Fn physical key transitions and global modifier permissions
- [ ] Touch-before-modifier rejection with real hardware
- [ ] Two-finger/three-finger native gestures and ordinary taps remain unaffected
- [ ] Slider actions and configured limits on actual devices
- [ ] Posted keyboard/media/text events, volume output variations, URL/file/application/Shortcuts execution
- [ ] Permission grants and revocation while running
- [ ] Sleep/wake, app focus changes, display changes, reconnect and missed releases
- [ ] Haptic feedback on supported hardware
- [ ] Overlay placement on multiple screens and live desktop switching
- [ ] Three-sample training and layout import/export through the UI
- [ ] macOS 14 and other claimed OS versions
- [ ] Intel support
- [ ] Performance/energy profiling on physical hardware
- [ ] Launch at login (feature not implemented)
- [ ] Developer ID signing, notarization, Gatekeeper and downloadable release

## Public-release gate

**Not met.** Global contact capture is unavailable, hardware behavior is unverified, and several planned features remain incomplete. Do not distribute this as a reliable global trackpad controller.

The completed milestone is the native local-fallback foundation. The next milestone must establish actual input feasibility and compatibility, then introduce a proper device manager/off-main input queue, permission/backend integration tests and real hardware acceptance evidence. Complete the remaining action/settings/onboarding features listed in README before evaluating the full acceptance checklist.
