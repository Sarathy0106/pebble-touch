import SwiftUI

@main
struct PebbleTouchApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .environment(appState)
        } label: {
            Label(
                Strings.App.name,
                systemImage: appState.settings.isEnabled
                    ? Strings.App.menuBarIcon
                    : Strings.App.menuBarDisabledIcon
            )
            .accessibilityLabel(Strings.Accessibility.menuBarButton)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(appState)
        }
    }
}
