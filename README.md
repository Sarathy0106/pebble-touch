# PebbleTouch

PebbleTouch is a lightweight macOS menu-bar utility (`LSUIElement`) that makes a MacBook Force Touch trackpad feel like running a finger over smooth pebbles by firing short, irregularly spaced haptic taps as you move the cursor or scroll.

## Requirements

- MacBook with a built-in Force Touch trackpad (haptics only fire while a finger is physically on the trackpad; external mice are unaffected)
- macOS 14.0+ (Apple Silicon)
- Xcode 16+ (or XcodeGen if regenerating `PebbleTouch.xcodeproj` from `project.yml`)

## Setup & Build

1. Open `PebbleTouch.xcodeproj` in Xcode and run the `PebbleTouch` scheme, **or** build from the terminal:
   ```bash
   xcodebuild -project PebbleTouch.xcodeproj -scheme PebbleTouch -configuration Debug -destination 'platform=macOS,arch=arm64' build
   ```
2. Run unit tests:
   ```bash
   xcodebuild -project PebbleTouch.xcodeproj -scheme PebbleTouch -configuration Debug -destination 'platform=macOS,arch=arm64' test
   ```
3. To regenerate the Xcode project after adding/removing files:
   ```bash
   xcodegen generate
   ```

## Permissions

- **Input Monitoring:** Global cursor movement and scroll monitoring outside PebbleTouch's own window uses `NSEvent.addGlobalMonitorForEvents`, which checks `CGPreflightListenEventAccess()`.
  - If Input Monitoring is not yet granted, PebbleTouch degrades gracefully (no crash, no background CPU) and shows a prompt in the menu-bar popover and Settings window to open **System Settings → Privacy & Security → Input Monitoring**.
  - **Accessibility permission is not required** for global mouse/scroll monitoring.
- **Test Feel Pad:** The **Test Feel** pad inside Settings uses a local window monitor while hovered, so you can test texture profiles immediately without granting Input Monitoring.

## How Texture Profiles Work

Because Apple's public `NSHapticFeedbackManager` API exposes only three fixed patterns (`.generic`, `.alignment`, `.levelChange`) with no waveform or intensity control, PebbleTouch creates a tactile pebble feel through **irregular spacing**, **rate limiting**, and **weighted pattern selection**:

1. **Irregular spacing:** Each time a tap fires, `HapticEngine` draws a new random travel threshold between `minSpacing` and `maxSpacing`, scaled inversely by your **Sensitivity** setting.
2. **Minimum interval:** `minIntervalMs` (default 12–18 ms) prevents rapid sweeps from blurring into a continuous buzz.
3. **Pause reset:** Pausing movement for more than 150 ms resets the distance accumulator so the next movement feels fresh.
4. **Momentum filtering:** Inertial/momentum scroll events are ignored unless `includeMomentumScroll` is `true`.

## Adding a New Profile

Profiles are data-driven in [PebbleTouch/Profiles/profiles.json](PebbleTouch/Profiles/profiles.json). To add a new profile, append an entry and rebuild:

```json
{
  "id": "wet-slate",
  "name": "Wet Slate",
  "subtitle": "Sparse, crisp ridges across smooth stone.",
  "minSpacing": 45,
  "maxSpacing": 90,
  "minIntervalMs": 15,
  "moveMultiplier": 1.0,
  "scrollMultiplier": 1.2,
  "includeMomentumScroll": false,
  "patternWeights": {
    "generic": 0.50,
    "alignment": 0.35,
    "levelChange": 0.15
  }
}
```

| Field | Description |
| :--- | :--- |
| `id` | Unique identifier persisted in `UserDefaults`. |
| `name` | Display name in the menu bar and Settings. |
| `subtitle` | Short description shown in Settings. |
| `minSpacing`, `maxSpacing` | Random threshold range (in points of travel) before a tap fires. |
| `minIntervalMs` | Minimum milliseconds between taps to prevent buzzing. |
| `moveMultiplier`, `scrollMultiplier` | Distance scaling per input source. |
| `includeMomentumScroll` | Whether inertial scroll events after lifting fingers trigger taps. |
| `patternWeights` | Relative weights for `generic`, `alignment`, and `levelChange`. |
