# Experimental global input

The packaged app starts a separate reader on Mac17,3 with macOS build 26C91. The reader loads MultitouchSupport dynamically and selects a single built-in surface. All private calls live in Sources/ContactReader/main.c. SwiftPM alone builds the editor. Scripts/build-app.sh builds, embeds and signs the helper too. Unsupported systems retain the local preview. Private APIs can change with any OS update and may limit App Store distribution.

The callback checks the contact count before reading a single record prefix. Multiple records veto the stroke without reading an array stride. With no modifier held the pipe sends occupancy changes only. With modifiers down it can transmit transient normalized positions. No touch paths are logged. The pipe is nonblocking and the app rejects stale input. The helper exits on pipe failure, loss of the parent or a stopped device. The app cancels on reader loss. Restart from Advanced after an error.

The current hardware modifier flags and the flags sampled alongside the contact must agree on the required combination. The default is Right Command. The local preview takes precedence while focused. The frontmost app selects the live layout. Releasing the modifier clears the path and overlay. A watchdog checks the key during activation and a 30-second limit requires a new press. A new finger must start after activation. The app never seizes the trackpad, suppresses clicks or moves the cursor. This also means native Command-clicks can happen alongside a control. Early slider changes cannot be undone by releasing the key.

## Evidence on this Mac

- The initial isolated callback probe received 6,390 frames, including 5,456 single-contact frames with valid normalized positions and 772 multi-contact frames. The observed phase mask was 0xfe. No malformed frames were reported. The device reported stopped after cleanup.
- The packaged app stayed connected in the background for 12 consecutive five-second samples. No held-key contact or release was recorded. Two subsequent 15-second tests with a simulated modifier received no frames. The signed reader found one built-in device, started and stopped in a separate one-minute probe, also with zero frames. These runs cannot establish reliability or explain the absence of new touches.
- 28 automated tests passed, including six hardware-session tests with synthetic inputs. They check key release, re-press before lift, multi-contact cancellation, missing end events, focus interruption and volume baseline behavior. No real action was dispatched in the hardware checks.
- Physical Right Command activation, overlay dismissal, actual slider effects, normal pointer response after release, sleep/wake and sustained operation across apps still need hands-on confirmation. No external trackpad or other OS build is certified.

## Repeating the test

In Advanced, turn on **Test global input without executing actions**. Note the hardware contact and release counters. Switch to another app, lift all fingers and hold Right Command. Draw in the centre, release the key while still moving and verify the overlay disappears immediately. Try an ordinary click and a two-finger scroll. Return to Advanced and check both counters. Repeat in a second app. Turn off test mode for live actions. Accessibility is needed for posted events. If the modifier is missed, check Input Monitoring in Permissions.

For a one-minute aggregate-only reader probe, quit Trajecta and run `dist/Trajecta.app/Contents/MacOS/ContactReader --probe` while performing the same sequence. The probe counts frames containing Right Command and subsequent frames without it. A zero count alone does not establish a fault or a pass.

The [community header](https://github.com/lauschue/Remotastic/blob/main/MultitouchSupport.h) informed the investigation of contact fields and phases. No external library or source file was incorporated. The runtime checks are specific to the tested system.
