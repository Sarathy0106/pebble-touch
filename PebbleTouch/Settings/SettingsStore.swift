import Foundation
import Observation
import ServiceManagement

@MainActor
@Observable
final class SettingsStore {
    private let defaults: UserDefaults
    var onEnabledChanged: ((Bool) -> Void)?

    var isEnabled: Bool {
        didSet {
            defaults.set(isEnabled, forKey: AppConstants.DefaultsKey.isEnabled)
            onEnabledChanged?(isEnabled)
        }
    }

    var selectedProfileID: String {
        didSet { defaults.set(selectedProfileID, forKey: AppConstants.DefaultsKey.selectedProfileID) }
    }

    var sensitivity: Double {
        didSet {
            let clamped = Self.clampSensitivity(sensitivity)
            if clamped != sensitivity {
                sensitivity = clamped
                return
            }
            defaults.set(sensitivity, forKey: AppConstants.DefaultsKey.sensitivity)
        }
    }

    var moveEnabled: Bool {
        didSet { defaults.set(moveEnabled, forKey: AppConstants.DefaultsKey.moveEnabled) }
    }

    var scrollEnabled: Bool {
        didSet { defaults.set(scrollEnabled, forKey: AppConstants.DefaultsKey.scrollEnabled) }
    }

    private(set) var launchAtLogin: Bool
    private(set) var launchAtLoginError: String?

    init(userDefaults: UserDefaults = .standard) {
        self.defaults = userDefaults

        if userDefaults.object(forKey: AppConstants.DefaultsKey.isEnabled) != nil {
            self.isEnabled = userDefaults.bool(forKey: AppConstants.DefaultsKey.isEnabled)
        } else {
            self.isEnabled = AppConstants.DefaultsValue.isEnabled
        }

        self.selectedProfileID = userDefaults.string(forKey: AppConstants.DefaultsKey.selectedProfileID)
            ?? AppConstants.DefaultsValue.selectedProfileID

        if userDefaults.object(forKey: AppConstants.DefaultsKey.sensitivity) != nil {
            self.sensitivity = Self.clampSensitivity(
                userDefaults.double(forKey: AppConstants.DefaultsKey.sensitivity)
            )
        } else {
            self.sensitivity = AppConstants.DefaultsValue.sensitivity
        }

        if userDefaults.object(forKey: AppConstants.DefaultsKey.moveEnabled) != nil {
            self.moveEnabled = userDefaults.bool(forKey: AppConstants.DefaultsKey.moveEnabled)
        } else {
            self.moveEnabled = AppConstants.DefaultsValue.moveEnabled
        }

        if userDefaults.object(forKey: AppConstants.DefaultsKey.scrollEnabled) != nil {
            self.scrollEnabled = userDefaults.bool(forKey: AppConstants.DefaultsKey.scrollEnabled)
        } else {
            self.scrollEnabled = AppConstants.DefaultsValue.scrollEnabled
        }

        self.launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        } catch {
            launchAtLoginError = error.localizedDescription
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    func refreshLaunchAtLoginStatus() {
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    private static func clampSensitivity(_ value: Double) -> Double {
        min(max(value, AppConstants.SensitivityRange.min), AppConstants.SensitivityRange.max)
    }
}
