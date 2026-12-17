import Foundation
import Testing
@testable import PebbleTouch

@MainActor
struct SettingsStoreTests {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "com.pebbletouch.tests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return .standard
        }
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    @Test
    func defaultValuesMatchConstants() {
        let defaults = makeIsolatedDefaults()
        let store = SettingsStore(userDefaults: defaults)

        #expect(store.isEnabled == AppConstants.DefaultsValue.isEnabled)
        #expect(store.selectedProfileID == AppConstants.DefaultsValue.selectedProfileID)
        #expect(store.sensitivity == AppConstants.DefaultsValue.sensitivity)
        #expect(store.moveEnabled == AppConstants.DefaultsValue.moveEnabled)
        #expect(store.scrollEnabled == AppConstants.DefaultsValue.scrollEnabled)
    }

    @Test
    func changesPersistAcrossInstances() {
        let defaults = makeIsolatedDefaults()
        let first = SettingsStore(userDefaults: defaults)
        first.isEnabled = false
        first.selectedProfileID = "large-stones"
        first.sensitivity = 1.5
        first.moveEnabled = false
        first.scrollEnabled = true

        let second = SettingsStore(userDefaults: defaults)
        #expect(second.isEnabled == false)
        #expect(second.selectedProfileID == "large-stones")
        #expect(second.sensitivity == 1.5)
        #expect(second.moveEnabled == false)
        #expect(second.scrollEnabled == true)
    }

    @Test
    func sensitivityIsClampedToValidRange() {
        let defaults = makeIsolatedDefaults()
        let store = SettingsStore(userDefaults: defaults)

        store.sensitivity = 0.01
        #expect(store.sensitivity == AppConstants.SensitivityRange.min)

        store.sensitivity = 10.0
        #expect(store.sensitivity == AppConstants.SensitivityRange.max)
    }
}
