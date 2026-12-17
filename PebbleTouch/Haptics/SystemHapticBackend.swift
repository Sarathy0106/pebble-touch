import AppKit

@MainActor
final class SystemHapticBackend: HapticBackend {
    func perform(_ pattern: HapticPattern) {
        let feedbackPattern: NSHapticFeedbackManager.FeedbackPattern = switch pattern {
        case .generic:
            .generic
        case .alignment:
            .alignment
        case .levelChange:
            .levelChange
        }
        NSHapticFeedbackManager.defaultPerformer.perform(feedbackPattern, performanceTime: .now)
    }
}
