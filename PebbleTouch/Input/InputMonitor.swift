import AppKit
import Observation

@MainActor
@Observable
final class InputMonitor {
    private var globalMonitor: Any?
    private let onDelta: (InputDelta) -> Void

    private(set) var isMonitoring = false

    init(onDelta: @escaping (InputDelta) -> Void) {
        self.onDelta = onDelta
    }

    func start() {
        guard globalMonitor == nil else { return }

        let mask: NSEvent.EventTypeMask = [
            .mouseMoved,
            .leftMouseDragged,
            .rightMouseDragged,
            .otherMouseDragged,
            .scrollWheel
        ]

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            MainActor.assumeIsolated {
                self?.handle(event)
            }
        }
        isMonitoring = globalMonitor != nil
    }

    func stop() {
        if let monitor = globalMonitor {
            NSEvent.removeMonitor(monitor)
            globalMonitor = nil
        }
        isMonitoring = false
    }

    private func handle(_ event: NSEvent) {
        switch event.type {
        case .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
            onDelta(
                InputDelta(
                    source: .move,
                    dx: event.deltaX,
                    dy: event.deltaY
                )
            )
        case .scrollWheel:
            onDelta(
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
    }
}
