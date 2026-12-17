import Foundation

enum AppConstants {
    enum DefaultsKey {
        static let isEnabled = "pebbletouch.isEnabled"
        static let selectedProfileID = "pebbletouch.selectedProfileID"
        static let sensitivity = "pebbletouch.sensitivity"
        static let moveEnabled = "pebbletouch.moveEnabled"
        static let scrollEnabled = "pebbletouch.scrollEnabled"
    }

    enum DefaultsValue {
        static let isEnabled = true
        static let selectedProfileID = "river-pebbles"
        static let sensitivity: Double = 1.0
        static let moveEnabled = true
        static let scrollEnabled = true
    }

    enum SensitivityRange {
        static let min: Double = 0.25
        static let max: Double = 2.0
        static let step: Double = 0.05
    }

    enum Engine {
        static let pauseResetIntervalSeconds: TimeInterval = 0.15
        static let defaultMinIntervalMs: Double = 12.0
    }

    enum Profiles {
        static let resourceName = "profiles"
        static let resourceExtension = "json"
    }

    enum UI {
        static let menuBarWidth: CGFloat = 290
        static let settingsWidth: CGFloat = 460
        static let settingsHeight: CGFloat = 520
    }

    enum Permissions {
        static let inputMonitoringSettingsURL =
            "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
    }
}
