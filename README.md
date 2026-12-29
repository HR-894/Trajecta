# Trajecta

**Every gesture has a path.**

Trajecta is an original, MIT-licensed native macOS control-pad application built with Swift 6, SwiftUI and AppKit. It explores temporary, modifier-held trackpad controls: edge sliders, top-row actions and custom one-stroke drawings.

**Experimental global input on Mac17,3 running build 26C91.** Use the packaged app. Right Command is the default. The helper has received physical contact frames on this Mac. The full key, action and release sequence still requires hands-on verification. Other hardware and OS builds fall back to local preview. See [hardware evidence](Docs/GLOBAL.md).

In Advanced, enable **Test global input without executing actions** for a dry run. Switch to another app, lift every finger, hold Right Command and touch the trackpad. Lift your finger to commit a button or drawing. Release the key first to cancel it. The system continues handling pointer movement, clicks, Command-clicks and multi-finger gestures throughout. A slider can already have changed a value before cancellation. Use the menu-bar toggle to pause. Global input is on by default for the matching device and build. Turn it off separately in Advanced.

## Implemented

- Native settings window with eleven sections and a menu-bar interface.
- Configurable left/right/either Command, Option, Control, Shift, Fn, and combinations.
- One-contact engine with release cancellation, timestamp checks, duplicate protection, multi-finger cancellation, and modifier-before-touch enforcement.
- Configurable left/right sliders and optional bottom slider; 1–8 editable top buttons with drag reordering and custom widths for small rows.
- Three-sample gesture training, normalized local templates, similarity checks, confidence threshold and runner-up margin.
- 31 application starter templates and 11 general templates, all editable. Application mappings are **keyboard shortcut mappings**, not verified integrations. Check bundle identifiers and shortcuts for your app version and keyboard layout.
- Global layout fallback and exact bundle-ID application resolver. Overview reports the resolved layout; the local preview deliberately uses the layout selected for editing.
- Atomic JSON persistence and validated layout import/export.
- Full/minimal/hidden non-activating overlays at the pointer or screen bottom.
- Permission diagnostics, privacy-safe diagnostic export, and optional AppKit haptic requests.
- Real action dispatch implementations behind explicit preview execution opt-in. Keyboard/media/text posting requires Accessibility. Hardware effects have not been manually validated.

## Screenshots

Screenshot placeholders for future hardware-verified release documentation:
- Overview in light and dark appearance.
- Control-pad preview with slider/button feedback.
- Gesture training and application layout editor.

The original app icon is included in `Resources/Assets.xcassets` and as an ICNS resource. No proprietary assets or third-party code were used.

## Requirements

- Deployment target: macOS 14.0 or later.
- Development: Xcode with Swift 6 support; tested compilation with Swift 6.4.4 on an Apple Silicon Mac.
- The current build targets the host architecture. Intel, macOS 14 runtime behavior, Magic Trackpad, multiple trackpads and multi-display hardware behavior are **not verified**.
- No account, service, API key or network connection is needed for editing or simulation.

## Build and installation

Open `Package.swift` in Xcode, or run:

```sh
Scripts/test.sh
Scripts/build-app.sh
open dist/Trajecta.app
```

`Scripts/build-app.sh` builds Release by default, assembles `dist/Trajecta.app`, signs it ad hoc, verifies the signature and validates Info.plist. For Debug use `CONFIGURATION=debug Scripts/build-app.sh`. The scripts keep compiler module caches in `.build`. An agent sandbox can prevent Xcode's `dsymutil` from completing; run the build in a normal developer terminal if that occurs.

To install locally, copy the generated app to your Applications directory. Ad-hoc builds are for local development; they are not notarized distribution artifacts. Rebuilding or moving an app may require re-granting permissions. No automatic installer changes system settings.

For Developer ID signing:

```sh
SIGNING_IDENTITY='Developer ID Application: YOUR IDENTITY' Scripts/build-app.sh
```

Optional notarization uses an existing `notarytool` Keychain profile:

```sh
SIGNING_IDENTITY='Developer ID Application: YOUR IDENTITY' \
NOTARY_PROFILE='your-existing-profile' Scripts/notarize.sh
```

The notarization script submits, waits, staples and verifies. No credentials are stored in this repository. Notarization and Gatekeeper distribution approval have not been performed. The app is not sandboxed because global input and posted input require a different deployment model; its entitlements file has no extra grants.

## First use and settings

1. Open the app and read the introduction.
2. In **Advanced**, choose an activation key or combination (default Right Command). All selected requirements must match. The indicator reports observed state.
3. In **Control Pad**, enable **Simulate held modifier**, then mouse-drag an edge, click a top button, or draw in the centre. The mode is clearly labelled SIMULATOR.
4. Inside the simulator, actions are previews by default. Global actions have a separate test switch in Advanced. The status footer shows results. **Execute real actions** opts into actual effects on the currently focused app, including Trajecta itself; leave it off while configuring.
5. To explore actual public touch delivery, enable **Use AppKit touches inside this view**, place the pointer over the pad, and hold the activation key before touching. This is view-local and experimentally unverified, never global input. Mouse drag simulation is disabled in this mode.
6. Releasing the activation key clears state and hides the overlay. The real modifier monitor has an active-only recovery timer and a 30-second safety lease; release and press again after expiry. Focus changes, sleep, session loss, pause and termination also cancel.

**Sliders:** real volume adjustments start from the current output level. Other sliders and simulations start at the configured midpoint. Adjust width, sensitivity, range, step (zero for smooth), inversion and haptic requests. Volume uses a capability-checked master output scalar; unsupported outputs return an error suggesting Volume Up/Down buttons. Discrete shortcut sliders are rate-limited. Brightness, keyboard brightness, playback position, and Custom A/B sliders are explicitly unavailable.

**Buttons:** edit label, SF Symbol and action. Drag the handle to another row or use arrow controls. Actions trigger on lift inside the original button. Width customization is used when there are at most three buttons.

**Appearance:** full, minimal or hidden overlays, positioned near the pointer or at the screen bottom. No animations are required, so Reduce Motion is respected. Panels do not take focus or intercept clicks. Custom free positioning is not yet implemented.

**Permissions:** Accessibility enables posted input; Input Monitoring may be required to observe modifiers outside the app. Use the explicit request buttons and refresh status. Settings wording varies across releases. No Screen Recording, Full Disk Access, microphone or camera permission is requested. Simulator and configuration features require none of these permissions.

## Layouts and templates

The first layout is the global fallback. Create additional layouts from **App Layouts** or **Templates**, edit their comma-separated bundle identifiers, and enable application matching. Matching is exact and case-sensitive; the first enabled match wins. Rename, duplicate and delete are available; the global entry cannot be deleted. Changes are local. Use Save after changing layout identity or matching fields; slider/button/gesture editors save automatically.

The resolver follows NSWorkspace application activation notifications. Global contacts use the matching layout. A focus change cancels the current stroke. Global execution excludes custom text, Shortcuts and open-item actions. Local preview selection is independent of the reported frontmost-app match. Template bundle IDs are starter guesses for some apps; update them from an observed frontmost identifier.

Import/export uses a schema-versioned JSON envelope. Imports enforce button counts, finite bounded settings, unique IDs, and normalized sample lengths. A new layout ID is assigned. Imported actions never auto-execute. HTTP/HTTPS URLs and existing local paths are validated at execution; executable documents/scripts are rejected. Explicit application actions can open `.app` bundles. Only assign trusted local macOS Shortcuts; they can have their own side effects. There is no arbitrary shell-command action.

## Training gestures

In **Drawn Gestures**, enter a name and select an action, then start training. Mouse-draw three consistent single strokes in the pad. Drawings are arc-length resampled to 64 points and uniformly scaled/translated; rotation and stroke direction remain significant, so left and right lines stay distinct. Inconsistent samples and samples too close to an existing gesture are rejected.

Recognition occurs only when the stroke completes. The best gesture must exceed the confidence threshold and the next-best gesture by the configured margin. Tiny taps produce no custom action; uncertain shapes produce an unknown indicator. Scores are distance-based similarity scores, not calibrated probabilities. Retraining replaces an existing template only after all three samples succeed. Cancelling preserves it. Raw paths are bounded, transient and never saved.

## Architecture

```text
Sources/
  TrajectaCore/          Codable models, catalog/templates, pure engine,
                        normalization/recognition, validated persistence
  Trajecta/
    App/                App lifecycle, main-actor state and orchestration
    Input/              Backend protocol, public-local adapter, simulator,
                        process adapter, modifier monitor
  ContactReader/        Isolated private framework helper built by build-app.sh
    Actions/            Availability checks and native dispatch
    Overlay/            Non-activating AppKit panel
    UI/                 Settings, editors, capture view and simulator
Tests/TrajectaCoreTests/ Hardware-independent XCTest suite
Resources/              Info.plist, entitlements, original app icon/catalog
Scripts/                Build, tests, signing, optional notarization, icon source
Docs/                   Feasibility, implementation log, QA and remaining work
```

The helper sends bounded, nonblocking pipe messages to a background reader. Stale frames are rejected before use. SwiftUI updates and dispatch run on the main actor. Schema 1 is the first version. Unknown schema versions preserve the original settings file.

## Privacy

No account, analytics, ads, telemetry or cloud storage. Settings and normalized training samples live at `~/Library/Application Support/Trajecta/settings.json`. User-configured text, paths and URLs are stored there in plain JSON; protect exports accordingly. Continuous/raw touch history is not persisted or uploaded. Diagnostics omit touch paths, custom text, local file paths and application IDs. The app makes no automatic network requests; explicitly configured URL or Shortcut actions may cause other apps to access the network.

## Troubleshooting

- **No global response** — Verify the packaged app is running and Advanced shows a connected trackpad. Release all keys and fingers. Leave the focused Control Pad preview, check Input Monitoring, then try again. Restart global input after a reader failure.
- **Modifier not detected:** check the selected side/combination, refresh permissions and restart after granting access. Release after focus changes or safety expiry before trying again. Use the simulated modifier to test independently.
- **No real action:** preview execution defaults off. Check permission status and the footer for errors. Keyboard shortcuts depend on the focused application and keyboard layout.
- **Volume fails:** the selected audio output may lack a writable master volume; try media volume buttons.
- **Gesture rejected:** use a longer, consistent shape; avoid a near-duplicate gesture. Excessively low confidence/margin settings reduce safety.
- **Settings cannot load:** the original file is preserved and saving is disabled for that session. Back it up and repair the JSON or move it aside before restarting. Never overwrite an unknown newer schema.
- **Unsigned-download warnings:** a local ad-hoc build is not a signed/notarized release. Build from reviewed source or use a future verified Developer ID release.

## Known limitations and roadmap

See [QA and remaining work](Docs/QA.md). The next milestone is hardware validation, not a public release. Remaining work includes:

- Extend physical activation, disconnect, sleep and release tests before widening the hardware allowlist.
- Hardware modifier, action, haptic, overlay, permission-revocation and sleep/wake tests.
- Full sequential onboarding with hardware test results, launch-at-login, custom overlay placement and richer live highlights.
- Complete action coverage (including display sleep), capability-aware brightness/seek alternatives, custom slider actions, current-value slider baselines, and confirmed application-specific mappings.
- In-place gesture action/icon editing, visual zone resizing, reset-layout workflow, and improved device diagnostics.
- Future schema migrations when a second schema exists; expanded permission/backend integration tests and UI automation.
- macOS 14/Intel/Magic Trackpad/multi-display compatibility checks, accessibility audit, performance profiling, Developer ID signing and notarization.

## Contributing

Run `Scripts/test.sh` and a Release build. Keep private APIs isolated, never add an unverified callback ABI, and include actual execution evidence for compatibility claims. Add regression tests for state transitions and document changed persistence schemas. Do not collect raw touch traces or introduce telemetry. Report issues with the privacy-safe diagnostics and reproduction steps.

## License

[MIT](LICENSE). No third-party dependencies.
