import AppKit
import SwiftUI

struct TestPadView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isHovered = false
    @State private var localMonitor: Any?
    @State private var pulseActive = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isHovered ? Color.accentColor.opacity(0.10) : Color.secondary.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            isHovered ? Color.accentColor.opacity(0.6) : Color.secondary.opacity(0.25),
                            lineWidth: 1
                        )
                )

            if isHovered && appState.settings.isEnabled {
                Circle()
                    .stroke(Color.accentColor.opacity(pulseActive ? 0.55 : 0.0), lineWidth: 2)
                    .frame(width: 48, height: 48)
                    .scaleEffect(reduceMotion ? 1.0 : (pulseActive ? 1.35 : 0.7))
            }

            VStack(spacing: 4) {
                Text(appState.settings.isEnabled ? Strings.Settings.testPadPrompt : Strings.Settings.testPadDisabled)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if isHovered, let pattern = appState.lastFiredPattern, appState.settings.isEnabled {
                    Text("\(appState.activeProfile.name) · \(pattern.rawValue)")
                        .font(.caption2.monospaced())
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 12)
        }
        .frame(height: 104)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Strings.Accessibility.testPad)
        .onHover { hovering in
            isHovered = hovering
            if hovering {
                startMonitoring()
            } else {
                stopMonitoring()
                pulseActive = false
            }
        }
        .onChange(of: appState.tapCount) { _, _ in
            guard isHovered, appState.settings.isEnabled else { return }
            triggerPulse()
        }
        .onDisappear {
            stopMonitoring()
        }
    }

    private func triggerPulse() {
        if reduceMotion {
            pulseActive = true
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(90))
                pulseActive = false
            }
            return
        }

        pulseActive = false
        withAnimation(.easeOut(duration: 0.14)) {
            pulseActive = true
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(150))
            withAnimation(.easeOut(duration: 0.12)) {
                pulseActive = false
            }
        }
    }

    private func startMonitoring() {
        guard localMonitor == nil else { return }

        let mask: NSEvent.EventTypeMask = [
            .mouseMoved,
            .leftMouseDragged,
            .rightMouseDragged,
            .otherMouseDragged,
            .scrollWheel
        ]

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { event in
            guard isHovered else { return event }

            switch event.type {
            case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
                appState.handleInputDelta(
                    InputDelta(source: .move, dx: event.deltaX, dy: event.deltaY)
                )
            case .scrollWheel:
                appState.handleInputDelta(
                    InputDelta(
                        source: .scroll,
                        dx: event.scrollingDeltaX,
                        dy: event.scrollingDeltaY,
                        isMomentum: !event.momentumPhase.isEmpty
                    )
                )
            default:
                break
            }
            return event
        }
    }

    private func stopMonitoring() {
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
    }
}
