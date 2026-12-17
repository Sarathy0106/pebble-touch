import AppKit
import CoreGraphics
import Observation

@MainActor
@Observable
final class PermissionService {
    private(set) var hasInputMonitoringAccess: Bool

    init() {
        self.hasInputMonitoringAccess = CGPreflightListenEventAccess()
    }

    @discardableResult
    func refresh() -> Bool {
        hasInputMonitoringAccess = CGPreflightListenEventAccess()
        return hasInputMonitoringAccess
    }

    @discardableResult
    func requestAccess() -> Bool {
        let granted = CGRequestListenEventAccess()
        hasInputMonitoringAccess = granted || CGPreflightListenEventAccess()
        return hasInputMonitoringAccess
    }

    func openSystemSettings() {
        guard let url = URL(string: AppConstants.Permissions.inputMonitoringSettingsURL) else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
