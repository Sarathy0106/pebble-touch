# Key Engineering Decisions

1. **Public `NSHapticFeedbackManager` behind `HapticBackend` protocol (no private APIs in v1)**
   - `MultitouchSupport.framework` / `MTActuator*` is undocumented and brittle across macOS releases. Wrapping `NSHapticFeedbackManager.defaultPerformer` behind `HapticBackend` keeps the engine decoupled so a private backend can be added later without changing engine logic, while keeping v1 stable and unit-testable via `MockHapticBackend`.

2. **Random spacing thresholds + 12 ms+ minimum interval**
   - Fixed-distance thresholds feel mechanical (like a ratchet). Drawing a fresh random threshold from `[minSpacing, maxSpacing]` after each tap creates an organic pebble feel, while enforcing `minIntervalMs` and dropping rate-limited overflow prevents rapid sweeps from blurring into a buzz.

3. **Injectable RNG and clock in `HapticEngine`**
   - Injecting `RandomNumberGenerator` and `() -> TimeInterval` makes all spacing, rate-limiting, pause-reset, and weighted-pattern tests 100% deterministic without trackpad hardware.

4. **Input Monitoring only (`CGPreflightListenEventAccess`), no Accessibility prompt**
   - Empirical testing on macOS confirmed `NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .scrollWheel])` does not require `AXIsProcessTrusted()`. `PermissionService` therefore only checks Input Monitoring and degrades gracefully if missing.

5. **Zero-idle-CPU event architecture**
   - `InputMonitor` installs its global monitor only when enabled and permitted, and `TestPadView` installs its local monitor only while hovered. The 150 ms pause reset is evaluated lazily from event timestamps rather than running a background timer.

6. **Explicit app activation for `LSUIElement` Settings**
   - Menu-bar apps with `LSUIElement = true` can open `Settings` windows behind other apps. Calling `NSApp.activate(ignoringOtherApps: true)` before `openSettings()` brings Settings cleanly to the front.

7. **Data-driven `profiles.json` and typed `SettingsStore`**
   - Texture tuning lives in `profiles.json` rather than code constants, and all `UserDefaults` keys are centralized in `AppConstants` and accessed through `@Observable` `SettingsStore`.
