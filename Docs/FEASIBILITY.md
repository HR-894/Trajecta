> Historical record of the first milestone. See [global input testing](GLOBAL.md) for the current backend and release status.

# Phase 0 — technical feasibility

Date: 2026-12-29. These are observations, not a hardware compatibility certification.

## Observed environment

- Empty initial workspace; no existing project or dependencies to preserve.
- macOS reports 27.3.1, build 26C91; Apple M5 MacBook Air, arm64.
- Xcode installed at `/Applications/Xcode.app`; Swift 6.4.4. Deployment target is macOS 14.
- IORegistry exposes `AppleMultitouchDevice` with product `Apple Internal Keyboard / Trackpad`.
- A read-only probe successfully loaded `/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport` and resolved `MTDeviceCreateList`, `MTRegisterContactFrameCallback`, `MTDeviceStart`, and `MTDeviceStop`.
- The probe process reported Accessibility = false and Input Monitoring = false. Permissions belong to the requesting executable; the packaged app must check its own status.
- No private contact callbacks were registered. No device was started or stopped through private APIs. No physical touch stream was captured or validated.

## Public API findings

Apple documents NSTouch contacts as latched to the view under the cursor. `normalizedPosition` uses 0…1 coordinates with origin at the lower left. `NSEvent.touches(matching:in:)` retrieves contacts from the event delivered to an application; passing nil does not establish a global contact subscription. SwiftUI mouse/drag gestures cannot substitute for raw global trackpad contacts.

Sources checked:
- [NSTouch](https://developer.apple.com/documentation/appkit/nstouch)
- [Handling Trackpad Events](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/EventOverview/HandlingTouchEvents/HandlingTouchEvents.html)
- [normalizedPosition](https://developer.apple.com/documentation/appkit/nstouch/normalizedposition)
- [CGPreflightListenEventAccess](https://developer.apple.com/documentation/coregraphics/cgpreflightlisteneventaccess())

The app therefore implements a public **view-local** capture view, not a global backend. Public event monitors and `CGEventSource.keyState` are used to observe modifiers without consuming events. Left/right distinctions use virtual key codes. Their pure matching logic is tested; physical global monitoring with permissions remains unverified.

## Private API decision

The framework and familiar symbols are present. This does **not** establish callback ABI, structure layout, device ownership, pressure semantics, threading, cancellation, reconnection, or OS compatibility. Calling an unverified callback structure on a newer OS would risk memory corruption. The enhanced module is a runtime capability probe that throws a clear unavailable error on start. It never invokes undocumented functions.

**Reliable global raw contact tracking has not been established on this Mac.** The current strategy is public-local input plus an explicit mouse simulator, with enhanced capture fail-closed. The normal app remains usable for editing, training, simulation, and import/export. There is no event suppression or pointer manipulation, so this implementation does not intercept normal system clicks or multi-finger gestures. It also cannot prevent simultaneous OS pointer movement during a future real control gesture; that requires separate careful validation.

No third-party code or dependencies were incorporated. The recognizer, models, state machine, templates, icon, and app code are original.

## Action feasibility

CoreGraphics event posting and AppKit media-event construction compile. They require relevant user permission and runtime testing. CoreAudio volume first checks for a writable master scalar; unsupported audio outputs return a visible error. Keyboard mappings depend on app shortcuts and keyboard layout. Screen/keyboard brightness and playback-position seeking have no validated implementation in this milestone and are labelled unavailable. No arbitrary shell runner exists.

## Next hardware milestone

1. Run the signed app on a developer-authorized Mac and verify modifier transitions and view-local contacts using the diagnostics/preview.
2. Establish a reviewed callback ABI for each proposed OS/hardware combination before enabling enhanced capture. Keep all declarations, device lifetime management, callbacks, and dynamic symbols in the isolated module.
3. Exercise contact lifecycle, resting fingers, multiple fingers, dropped frames, sleep/wake, disconnect, and permission revocation with timestamped assertions without persisting raw touch paths.
4. Validate built-in and Magic Trackpad independently. Never infer multiple-device support from discovery.
5. Decide whether a global implementation can coexist safely with normal gestures. If it cannot, keep the local-only product explicitly labelled.

Private API use may limit App Store eligibility and introduce compatibility risks. Direct signing/notarization does not prove API compatibility. Neither notarization nor App Store approval is claimed.
