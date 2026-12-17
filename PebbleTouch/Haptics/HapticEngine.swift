import Foundation

enum InputSourceKind: Sendable {
    case move
    case scroll
}

struct InputDelta: Sendable {
    let source: InputSourceKind
    let dx: Double
    let dy: Double
    let isMomentum: Bool

    init(source: InputSourceKind, dx: Double, dy: Double, isMomentum: Bool = false) {
        self.source = source
        self.dx = dx
        self.dy = dy
        self.isMomentum = isMomentum
    }
}

@MainActor
final class HapticEngine {
    private let backend: HapticBackend
    private let now: () -> TimeInterval
    private var rng: any RandomNumberGenerator
    private let pauseResetInterval: TimeInterval

    private(set) var profile: TextureProfile
    private(set) var sensitivity: Double

    private var accumulatedDistance: Double = 0
    private var currentThreshold: Double = 0
    private var lastTapTime: TimeInterval?
    private var lastInputTime: TimeInterval?

    init(
        backend: HapticBackend,
        profile: TextureProfile,
        sensitivity: Double = AppConstants.DefaultsValue.sensitivity,
        pauseResetInterval: TimeInterval = AppConstants.Engine.pauseResetIntervalSeconds,
        rng: any RandomNumberGenerator = SystemRandomNumberGenerator(),
        now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
    ) {
        self.backend = backend
        self.profile = profile
        self.sensitivity = max(AppConstants.SensitivityRange.min, sensitivity)
        self.pauseResetInterval = pauseResetInterval
        self.rng = rng
        self.now = now
        self.currentThreshold = Self.sampleThreshold(
            profile: profile,
            sensitivity: self.sensitivity,
            rng: &self.rng
        )
    }

    func update(profile: TextureProfile, sensitivity: Double) {
        let clampedSensitivity = min(
            max(sensitivity, AppConstants.SensitivityRange.min),
            AppConstants.SensitivityRange.max
        )
        let profileChanged = self.profile != profile
        let sensitivityChanged = self.sensitivity != clampedSensitivity
        guard profileChanged || sensitivityChanged else { return }

        self.profile = profile
        self.sensitivity = clampedSensitivity
        reset()
    }

    func reset() {
        accumulatedDistance = 0
        lastInputTime = nil
        currentThreshold = Self.sampleThreshold(
            profile: profile,
            sensitivity: sensitivity,
            rng: &rng
        )
    }

    @discardableResult
    func process(_ delta: InputDelta) -> HapticPattern? {
        if delta.source == .scroll && delta.isMomentum && !profile.includeMomentumScroll {
            return nil
        }

        let currentTime = now()

        if let previousInput = lastInputTime, currentTime - previousInput > pauseResetInterval {
            accumulatedDistance = 0
            currentThreshold = Self.sampleThreshold(
                profile: profile,
                sensitivity: sensitivity,
                rng: &rng
            )
        }
        lastInputTime = currentTime

        let rawDistance = hypot(delta.dx, delta.dy)
        guard rawDistance > 0 else { return nil }

        let multiplier = delta.source == .move ? profile.moveMultiplier : profile.scrollMultiplier
        accumulatedDistance += rawDistance * multiplier

        guard accumulatedDistance >= currentThreshold else { return nil }

        let minIntervalSeconds = profile.minIntervalMs / 1000.0
        if let previousTap = lastTapTime, currentTime - previousTap < minIntervalSeconds {
            // Drop excess accumulation while rate-limited so fast sweeps do not queue a buzz.
            accumulatedDistance = 0
            return nil
        }

        let pattern = Self.pickPattern(weights: profile.patternWeights, rng: &rng)
        backend.perform(pattern)
        lastTapTime = currentTime
        accumulatedDistance = 0
        currentThreshold = Self.sampleThreshold(
            profile: profile,
            sensitivity: sensitivity,
            rng: &rng
        )
        return pattern
    }

    private static func sampleThreshold(
        profile: TextureProfile,
        sensitivity: Double,
        rng: inout any RandomNumberGenerator
    ) -> Double {
        let lower = min(profile.minSpacing, profile.maxSpacing)
        let upper = max(profile.minSpacing, profile.maxSpacing)
        let baseSpacing = lower == upper
            ? lower
            : Double.random(in: lower...upper, using: &rng)
        return max(1.0, baseSpacing / max(AppConstants.SensitivityRange.min, sensitivity))
    }

    private static func pickPattern(
        weights: PatternWeights,
        rng: inout any RandomNumberGenerator
    ) -> HapticPattern {
        let entries: [(HapticPattern, Double)] = [
            (.generic, max(0, weights.generic)),
            (.alignment, max(0, weights.alignment)),
            (.levelChange, max(0, weights.levelChange))
        ]
        let total = entries.reduce(0.0) { $0 + $1.1 }
        guard total > 0 else { return .generic }

        let target = Double.random(in: 0..<total, using: &rng)
        var cumulative = 0.0
        for (pattern, weight) in entries where weight > 0 {
            cumulative += weight
            if target < cumulative {
                return pattern
            }
        }
        return .generic
    }
}
