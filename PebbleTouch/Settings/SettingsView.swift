import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var settings = appState.settings

        Form {
            if !appState.permissions.hasInputMonitoringAccess {
                Section(Strings.Permissions.missingTitle) {
                    Text(Strings.Permissions.missingExplanation)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack {
                        Button(Strings.Permissions.openSettingsButton) {
                            appState.requestInputMonitoringAccess()
                        }

                        Button(Strings.Permissions.recheckButton) {
                            appState.refreshPermissions()
                        }
                    }
                }
            }

            if let loadError = appState.profileLoadError {
                Section {
                    Text(loadError.localizedDescription)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            Section(Strings.Settings.generalSection) {
                Toggle(Strings.MenuBar.enabledToggle, isOn: $settings.isEnabled)

                VStack(alignment: .leading, spacing: 4) {
                    Picker(Strings.Settings.profileLabel, selection: $settings.selectedProfileID) {
                        ForEach(appState.profiles) { profile in
                            Text(profile.name).tag(profile.id)
                        }
                    }
                    .accessibilityLabel(Strings.Accessibility.profilePicker)

                    if !appState.activeProfile.subtitle.isEmpty {
                        Text(appState.activeProfile.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                LabeledContent(Strings.Settings.sensitivityLabel) {
                    VStack(alignment: .trailing, spacing: 2) {
                        HStack {
                            Slider(
                                value: $settings.sensitivity,
                                in: AppConstants.SensitivityRange.min...AppConstants.SensitivityRange.max,
                                step: AppConstants.SensitivityRange.step
                            )
                            .accessibilityLabel(Strings.Accessibility.sensitivitySlider)

                            Text(settings.sensitivity, format: .number.precision(.fractionLength(2)))
                                .font(.body.monospacedDigit())
                                .frame(width: 40, alignment: .trailing)
                        }

                        HStack {
                            Text(Strings.Settings.sensitivitySparser)
                            Spacer()
                            Text(Strings.Settings.sensitivityDenser)
                        }
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    }
                }
            }

            Section(Strings.Settings.sourcesSection) {
                Toggle(Strings.Settings.moveToggle, isOn: $settings.moveEnabled)
                Toggle(Strings.Settings.scrollToggle, isOn: $settings.scrollEnabled)
            }

            Section(Strings.Settings.testPadSection) {
                TestPadView()
            }

            Section(Strings.Settings.systemSection) {
                Toggle(
                    Strings.Settings.launchAtLoginToggle,
                    isOn: Binding(
                        get: { settings.launchAtLogin },
                        set: { settings.setLaunchAtLogin($0) }
                    )
                )

                if let error = settings.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
        .formStyle(.grouped)
        .frame(
            width: AppConstants.UI.settingsWidth,
            height: AppConstants.UI.settingsHeight
        )
        .onAppear {
            appState.refreshPermissions()
            settings.refreshLaunchAtLoginStatus()
        }
    }
}
