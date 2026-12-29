<p align="center">
  <img src="Docs/assets/trajecta-hero.svg" alt="Trajecta — 3D animated modifier-held macOS trackpad control pad" width="100%">
</p>

# Trajecta

**Every gesture has a path.**

Trajecta is an original, MIT-licensed native macOS control-pad application built with Swift 6, SwiftUI and AppKit. It turns your trackpad into a temporary, modifier-held control surface: edge sliders, top-row action buttons and custom one-stroke drawings.

**Experimental global input on verified targets (`Mac17,3` running build `26C91`).** Use the packaged app. Right Command is the default activation key. The isolated `ContactReader` helper checks an explicit `verified_targets[]` allowlist before streaming and provides a developer-only `--probe-unverified` read-only probe flag for testing new OS builds before adding them to the allowlist. Other hardware and OS builds fall back to local preview. See [hardware evidence](Docs/GLOBAL.md).

In **Advanced**, enable **Test global input without executing actions** for a dry run. Switch to another app, lift every finger, hold Right Command and touch the trackpad. Lift your finger to commit a button or drawing. Release the key first to cancel it. The system continues handling pointer movement, clicks, Command-clicks and multi-finger gestures throughout. A slider can already have changed a value before cancellation. Use the menu-bar toggle to pause. Global input is on by default for verified targets; turn it off separately in **Advanced**.

<p align="center">
  <img src="Docs/assets/trajecta-pipeline.svg" alt="Trajecta input, safety gate and dispatch pipeline" width="100%">
</p>

## Implemented & recent updates

- Native settings window with eleven sections and a menu-bar interface.
- **Layered, animated 3D-style control-pad artwork** (`PadArtwork` in `PadView.swift` and `MainView.swift`) with hover lift, glowing path trails and Reduce Motion support — drawn natively in SwiftUI without a Blender runtime or external model assets.
- **Opt-in update check** (`UpdateChecker.swift`) in **About** that finds the latest stable GitHub release and downloads its `.dmg` or `.zip` asset to Downloads; updates are never installed automatically.
- **Accurate slider delta flushing** (`sentValues` tracking in `AppState.swift`): throttled updates dispatch deltas relative to the last *sent* value (preventing lost movement between 60 ms intervals), and normal lift (`.ended`) performs a final unthrottled flush while cancellations do not.
- **Per-button `Allow globally` opt-in**: Open URL, Open File, Open Application, Type Text and Run macOS Shortcut actions require explicit per-button opt-in to run in global mode (`ControlPadEngine.lastActionAllowedGlobally`). Imported layouts always reset `allowGlobal` to `false`. Backwards-compatible decoding uses `decodeIfPresent` so older `settings.json` and exported layouts continue to load cleanly.
- **Smart ButtonEditor syncing**: changing a button's action updates its `label` and `icon` when they still match the previous action's defaults, and resets `allowGlobal` to `false` whenever the action ID changes.
- **Fixed `Jump to Definition` key code**: corrected from virtual key code `1` (`S`) to `38` (`J`) for `⌃⌘J` in Xcode.
- **Jitter-resistant gesture normalization**: `ShapeRecognitionEngine.normalize` now requires a bounding-box size `>= 0.08` (previously `> 0.001`), preventing stationary finger jitter from scaling up into accidental shapes.
- **`ContactReader` target allowlist & probe flag**: `Mac17,3` / `26C91` moved into `verified_targets[]`; `--stream` and `--probe` strictly enforce the allowlist, while `--probe-unverified` runs a read-only diagnostic probe with a warning on unverified machines/builds.
- **GitHub Actions CI** (`.github/workflows/ci.yml`): runs `Scripts/test.sh` and `Scripts/build-app.sh` on `macos-15` for pushes to `main` and pull requests.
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

The original app icon is included in `Resources/Assets.xcassets` and as an ICNS resource (`Scripts/package-icon.py`). No proprietary assets or third-party code were used.

## Requirements

- Deployment target: macOS 14.0 or later.
- Development: Xcode with Swift 6 support; tested compilation with Swift 6.4.4 on an Apple Silicon Mac.
- CI: GitHub Actions `macos-15` runner (`.github/workflows/ci.yml`).
- The current build targets the host architecture. Intel, macOS 14 runtime behavior, Magic Trackpad, multiple trackpads and multi-display hardware behavior are **not verified**.
- No account, service or API key is needed for editing or simulation. Internet access is needed only for an explicitly requested update check/download or configured URL actions.

## Build and installation

Open `Package.swift` in Xcode, or run:

```sh
Scripts/test.sh
Scripts/build-app.sh
open dist/Trajecta.app
```

`Scripts/build-app.sh` builds Release by default, assembles `dist/Trajecta.app`, compiles `ContactReader` with `-Wall -Werror`, signs ad hoc, verifies the signature and validates `Info.plist`. For Debug use `CONFIGURATION=debug Scripts/build-app.sh`. The scripts keep compiler module caches in `.build`.

To test `ContactReader` read-only on a newer macOS build or different Mac model (never streams input):

```sh
dist/Trajecta.app/Contents/MacOS/ContactReader --probe-unverified
```

To install locally, copy the generated app to your Applications directory. Ad-hoc builds are for local development; they are not notarized distribution artifacts. Rebuilding or moving an app may require re-granting permissions. No automatic installer changes system settings.

In **About**, choose **Check for Updates** to compare the installed version with the latest stable GitHub release. If a newer release includes a `.dmg` or `.zip` asset, choose **Download** to save it to Downloads. Trajecta does not install or launch the downloaded file. A release must be published with one of those assets for the in-app download to be available; no stable release is currently published.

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

**Sliders:** real volume adjustments start from the current output level and seed `sentValues` at touch-down. Other sliders and simulations start at the configured midpoint. Throttled dispatches (60 ms) compute deltas from the last sent value, and a normal `.ended` lift flushes any remaining change immediately. Adjust width, sensitivity, range, step (zero for smooth), inversion and haptic requests. Volume uses a capability-checked master output scalar; unsupported outputs return an error suggesting Volume Up/Down buttons. Discrete shortcut sliders are rate-limited. Brightness, keyboard brightness, playback position, and Custom A/B sliders are explicitly unavailable.

**Buttons:** edit label, SF Symbol and action. Changing an action updates default labels/icons automatically and resets `Allow globally`. For Open URL, Open File, Open Application, Type Text and Shortcut actions, enable **Allow globally** per button if you want it to run outside Trajecta while the activation key is held. Drag the handle to another row or use arrow controls. Actions trigger on lift inside the original button. Width customization is used when there are at most three buttons.

**Appearance:** full, minimal or hidden overlays, positioned near the pointer or at the screen bottom. Transitions and 3D hover lift respect Reduce Motion. Panels do not take focus or intercept clicks. Custom free positioning is not yet implemented.

**Permissions:** Accessibility enables posted input; Input Monitoring may be required to observe modifiers outside the app. Use the explicit request buttons and refresh status. Settings wording varies across releases. No Screen Recording, Full Disk Access, microphone or camera permission is requested. Simulator and configuration features require none of these permissions.

## Layouts and templates

The first layout is the global fallback. Create additional layouts from **App Layouts** or **Templates**, edit their comma-separated bundle identifiers, and enable application matching. Matching is exact and case-sensitive; the first enabled match wins. Rename, duplicate and delete are available; the global entry cannot be deleted. Changes are local. Use Save after changing layout identity or matching fields; slider/button/gesture editors save automatically.

The resolver follows `NSWorkspace` application activation notifications. Global contacts use the matching layout. A focus change cancels the current stroke. In global mode, custom text, Shortcuts and open-item actions run only on buttons where **Allow globally** is explicitly enabled. Local preview selection is independent of the reported frontmost-app match. Template bundle IDs are starter guesses for some apps; update them from an observed frontmost identifier.

Import/export uses a schema-versioned JSON envelope. Imports enforce button counts, finite bounded settings, unique IDs, and normalized sample lengths. A new layout ID is assigned and `Allow globally` is forced off for all imported buttons. Older button JSON without `allowGlobal` decodes safely as `false`. HTTP/HTTPS URLs and existing local paths are validated at execution; executable documents/scripts are rejected. Explicit application actions can open `.app` bundles. Only assign trusted local macOS Shortcuts; they can have their own side effects. There is no arbitrary shell-command action.

## Training gestures

In **Drawn Gestures**, enter a name and select an action, then start training. Mouse-draw three consistent single strokes in the pad. Drawings are arc-length resampled to 64 points and uniformly scaled/translated; rotation and stroke direction remain significant, so left and right lines stay distinct. Both total arc length and bounding-box size must be at least `0.08` so stationary jitter is rejected. Inconsistent samples and samples too close to an existing gesture are rejected.

Recognition occurs only when the stroke completes. The best gesture must exceed the confidence threshold and the next-best gesture by the configured margin. Tiny taps produce no custom action; uncertain shapes produce an unknown indicator. Scores are distance-based similarity scores, not calibrated probabilities. Retraining replaces an existing template only after all three samples succeed. Cancelling preserves it. Raw paths are bounded, transient and never saved.

## Architecture

```text
.github/workflows/
  ci.yml                  macOS-15 build & unit test workflow
Sources/
  TrajectaCore/           Codable models (decodeIfPresent compat), catalog/templates,
                          pure engine, normalization/recognition, validated persistence
  Trajecta/
    App/                  App lifecycle, main-actor state, slider flush, UpdateChecker
    Input/                Backend protocol, public-local adapter, simulator,
                          process adapter, modifier monitor
    Actions/              Availability checks and native dispatch
    Overlay/              Non-activating AppKit panel
    UI/                   Settings, editors, animated 3D PadArtwork & simulator
  ContactReader/          Isolated private framework helper (verified_targets[] allowlist
                          + --probe-unverified), built by Scripts/build-app.sh
Tests/TrajectaCoreTests/  Hardware-independent XCTest suite (30 tests)
Resources/                Info.plist, entitlements, original app icon/catalog
Scripts/                  Build, tests, signing, optional notarization, icon packaging
Docs/                     Feasibility, implementation log, QA and animated SVG assets
```

The helper sends bounded, nonblocking pipe messages to a background reader. Stale frames are rejected before use. SwiftUI updates and dispatch run on the main actor. Schema 1 is the first version. Unknown schema versions preserve the original settings file.

## Privacy

No account, analytics, ads, telemetry or cloud storage. Settings and normalized training samples live at `~/Library/Application Support/Trajecta/settings.json`. User-configured text, paths and URLs are stored there in plain JSON; protect exports accordingly. Continuous/raw touch history is not persisted or uploaded. Diagnostics omit touch paths, custom text, local file paths and application IDs. Update requests and downloads only occur after the user selects the update controls; explicitly configured URL or Shortcut actions may also cause network access.

## Troubleshooting

- **No global response** — Verify the packaged app is running and **Advanced** shows a connected trackpad. Release all keys and fingers. Leave the focused Control Pad preview, check Input Monitoring, then try again. Restart global input after a reader failure.
- **Unverified target exit code 2** — `ContactReader` only streams on `(hw.model, kern.osversion)` pairs listed in `verified_targets[]`. Test a new build read-only with `--probe-unverified` before adding it to the allowlist.
- **Modifier not detected:** check the selected side/combination, refresh permissions and restart after granting access. Release after focus changes or safety expiry before trying again. Use the simulated modifier to test independently.
- **Custom action skipped in global mode:** open **Buttons** and enable **Allow globally** on that button (it is disabled by default and always cleared on import).
- **No real action:** preview execution defaults off. Check permission status and the footer for errors. Keyboard shortcuts depend on the focused application and keyboard layout.
- **Volume fails:** the selected audio output may lack a writable master volume; try media volume buttons.
- **Gesture rejected:** use a longer, consistent shape (arc length and bounding box `≥ 0.08`); avoid a near-duplicate gesture. Excessively low confidence/margin settings reduce safety.
- **Settings cannot load:** the original file is preserved and saving is disabled for that session. Back it up and repair the JSON or move it aside before restarting. Never overwrite an unknown newer schema.
- **Unsigned-download warnings:** a local ad-hoc build is not a signed/notarized release. Build from reviewed source or use a future verified Developer ID release.

## Known limitations and roadmap

See [QA and remaining work](Docs/QA.md). The next milestone is hardware validation, not a public release. Remaining work includes:

- Extend physical activation, disconnect, sleep and release tests before widening the `verified_targets[]` allowlist.
- Larger step defaults for discrete sliders (tabs, undo/redo, desktops), `ContactReader` auto-restart on pipe saturation, `NSHostingView` reuse in `OverlayCoordinator`, and `decodeIfPresent` across future `AppSettings` fields.
- Hardware modifier, action, haptic, overlay, permission-revocation and sleep/wake tests (including posted shortcuts while Right Command is held).
- Full sequential onboarding with hardware test results, launch-at-login, custom overlay placement and richer live highlights.
- Complete action coverage (including display sleep), capability-aware brightness/seek alternatives, custom slider actions, current-value slider baselines, and confirmed application-specific mappings.
- In-place gesture action/icon editing, visual zone resizing, reset-layout workflow, and improved device diagnostics.
- Future schema migrations when a second schema exists; expanded permission/backend integration tests and UI automation.
- macOS 14/Intel/Magic Trackpad/multi-display compatibility checks, accessibility audit, performance profiling, Developer ID signing and notarization.

## Contributing

Run `Scripts/test.sh` and a Release build. Keep private APIs isolated, never add an unverified callback ABI, and include actual execution evidence for compatibility claims. Add regression tests for state transitions and document changed persistence schemas. Do not collect raw touch traces or introduce telemetry. Report issues with the privacy-safe diagnostics and reproduction steps.

## License

[MIT](LICENSE). No third-party dependencies.
