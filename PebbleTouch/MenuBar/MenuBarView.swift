import AppKit
import SwiftUI

struct MenuBarView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        @Bindable var settings = appState.settings

        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: $settings.isEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Strings.MenuBar.enabledToggle)
                        .font(.headline)
                    statusSubtitle
                }
            }
            .toggleStyle(.switch)

            if !appState.permissions.hasInputMonitoringAccess {
                VStack(alignment: .leading, spacing: 6) {
                    Text(Strings.Permissions.missingExplanation)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack {
                        Button(Strings.Permissions.openSettingsButton) {
                            appState.requestInputMonitoringAccess()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)

                        Button(Strings.Permissions.recheckButton) {
                            appState.refreshPermissions()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .padding(8)
                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text(Strings.MenuBar.profileLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Picker(Strings.MenuBar.profileLabel, selection: $settings.selectedProfileID) {
                    ForEach(appState.profiles) { profile in
                        Text(profile.name).tag(profile.id)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(Strings.MenuBar.sensitivityLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(settings.sensitivity, format: .number.precision(.fractionLength(2)))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                Slider(
                    value: $settings.sensitivity,
                    in: AppConstants.SensitivityRange.min...AppConstants.SensitivityRange.max,
                    step: AppConstants.SensitivityRange.step
                )
                .accessibilityLabel(Strings.Accessibility.sensitivitySlider)
            }

            Divider()

            HStack {
                Button(Strings.MenuBar.openSettings) {
                    // LSUIElement apps stay behind other windows unless explicitly activated.
                    NSApp.activate(ignoringOtherApps: true)
                    openSettings()
                }
                .buttonStyle(.borderless)

                Spacer()

                Button(Strings.MenuBar.quit) {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(width: AppConstants.UI.menuBarWidth)
        .onAppear {
            appState.refreshPermissions()
        }
    }

    @ViewBuilder
    private var statusSubtitle: some View {
        if !appState.settings.isEnabled {
            Text(Strings.MenuBar.statusPaused)
                .font(.caption)
                .foregroundStyle(.secondary)
        } else if !appState.permissions.hasInputMonitoringAccess {
            Text(Strings.Permissions.missingTitle)
                .font(.caption)
                .foregroundStyle(.orange)
        } else {
            Text(Strings.MenuBar.statusActive)
                .font(.caption)
                .foregroundStyle(.green)
        }
    }
}
