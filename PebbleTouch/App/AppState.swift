import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class AppState {
    let settings: SettingsStore
    let profiles: [TextureProfile]
    let profileLoadError: Error?
    let engine: HapticEngine
    let permissions: PermissionService

    private(set) var lastFiredPattern: HapticPattern?
    private(set) var tapCount: Int = 0

    private let backend: HapticBackend
    private var inputMonitor: InputMonitor?
    private var wakeObserver: NSObjectProtocol?

    var activeProfile: TextureProfile {
        profiles.first { $0.id == settings.selectedProfileID }
            ?? profiles.first
            ?? ProfileLoader.fallbackProfile
    }

    var isGlobalMonitoringActive: Bool {
        inputMonitor?.isMonitoring ?? false
    }

    init(
        settings: SettingsStore? = nil,
        backend: HapticBackend? = nil,
        permissions: PermissionService? = nil,
        profileBundle: Bundle = .main,
        enableGlobalMonitor: Bool = true
    ) {
        let resolvedSettings = settings ?? SettingsStore()
        let loaded = ProfileLoader.loadProfilesOrDefault(from: profileBundle)
        let resolvedBackend = backend ?? MultitouchHapticBackend()
        let resolvedPermissions = permissions ?? PermissionService()
        let initialProfile = loaded.profiles.first { $0.id == resolvedSettings.selectedProfileID }
            ?? loaded.profiles.first
            ?? ProfileLoader.fallbackProfile

        self.settings = resolvedSettings
        self.profiles = loaded.profiles
        self.profileLoadError = loaded.error
        self.permissions = resolvedPermissions
        self.backend = resolvedBackend
        self.engine = HapticEngine(
            backend: resolvedBackend,
            profile: initialProfile,
            sensitivity: resolvedSettings.sensitivity
        )

        if enableGlobalMonitor {
            self.inputMonitor = InputMonitor { [weak self] delta in
                self?.handleInputDelta(delta)
            }
            resolvedSettings.onEnabledChanged = { [weak self] _ in
                self?.syncMonitoringState()
            }
            wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didWakeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.engine.reset()
                    (self?.backend as? MultitouchHapticBackend)?.reconnect()
                    self?.refreshPermissions()
                }
            }
            syncMonitoringState()
        }
    }

    func handleInputDelta(_ delta: InputDelta) {
        guard settings.isEnabled else { return }

        switch delta.source {
        case .move where !settings.moveEnabled:
            return
        case .scroll where !settings.scrollEnabled:
            return
        default:
            break
        }

        engine.update(profile: activeProfile, sensitivity: settings.sensitivity)
        if let fired = engine.process(delta) {
            lastFiredPattern = fired
            tapCount &+= 1
        }
    }

    func refreshPermissions() {
        permissions.refresh()
        syncMonitoringState()
    }

    func requestInputMonitoringAccess() {
        if !permissions.requestAccess() {
            permissions.openSystemSettings()
        }
        syncMonitoringState()
    }

    func syncMonitoringState() {
        guard let inputMonitor else { return }

        if settings.isEnabled && permissions.hasInputMonitoringAccess {
            inputMonitor.start()
        } else {
            inputMonitor.stop()
            engine.reset()
        }
    }
}
