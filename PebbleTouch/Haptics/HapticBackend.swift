import Foundation

enum HapticPattern: String, Codable, CaseIterable, Sendable {
    case generic
    case alignment
    case levelChange
}

@MainActor
protocol HapticBackend {
    func perform(_ pattern: HapticPattern)
}
