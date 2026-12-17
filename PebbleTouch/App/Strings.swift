import Foundation

enum Strings {
    enum App {
        static let name = String(localized: "PebbleTouch")
        static let menuBarIcon = "circle.grid.3x3.fill"
        static let menuBarDisabledIcon = "circle.grid.3x3"
    }

    enum MenuBar {
        static let enabledToggle = String(localized: "Enable Haptic Texture")
        static let statusActive = String(localized: "Active")
        static let statusPaused = String(localized: "Disabled")
        static let profileLabel = String(localized: "Texture")
        static let sensitivityLabel = String(localized: "Sensitivity")
        static let openSettings = String(localized: "Settings…")
        static let quit = String(localized: "Quit PebbleTouch")
    }

    enum Settings {
        static let windowTitle = String(localized: "PebbleTouch Settings")
        static let generalSection = String(localized: "General")
        static let profileLabel = String(localized: "Texture Profile")
        static let sensitivityLabel = String(localized: "Sensitivity")
        static let sourcesSection = String(localized: "Input Sources")
        static let moveToggle = String(localized: "Cursor movement")
        static let scrollToggle = String(localized: "Trackpad scrolling")
        static let systemSection = String(localized: "System")
        static let launchAtLoginToggle = String(localized: "Launch at login")
        static let sensitivitySparser = String(localized: "Sparser")
        static let sensitivityDenser = String(localized: "Denser")
        static let testPadSection = String(localized: "Test Feel")
        static let testPadPrompt = String(localized: "Move cursor or scroll here to feel the selected texture.")
        static let testPadDisabled = String(localized: "Enable PebbleTouch to feel haptics.")
    }

    enum Profile {
        static let riverPebblesName = String(localized: "River Pebbles")
    }

    enum Accessibility {
        static let menuBarButton = String(localized: "PebbleTouch menu")
        static let sensitivitySlider = String(localized: "Pebble sensitivity")
        static let testPad = String(localized: "Haptic test pad")
        static let profilePicker = String(localized: "Texture profile")
    }

    enum Permissions {
        static let missingTitle = String(localized: "Input Monitoring Needed")
        static let missingExplanation = String(
            localized: "PebbleTouch needs Input Monitoring to feel trackpad movement and scrolling outside this window."
        )
        static let openSettingsButton = String(localized: "Open Settings")
        static let recheckButton = String(localized: "Re-check")
    }
}
