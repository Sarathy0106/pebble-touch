import Foundation
import Testing
@testable import PebbleTouch

private struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

@MainActor
private final class MockHapticBackend: HapticBackend {
    private(set) var firedPatterns: [HapticPattern] = []

    func perform(_ pattern: HapticPattern) {
        firedPatterns.append(pattern)
    }
}

@MainActor
private final class TestClock {
    var currentTime: TimeInterval = 100.0

    func advance(by seconds: TimeInterval) {
        currentTime += seconds
    }
}

@MainActor
struct HapticEngineTests {
    private func makeProfile(
        minSpacing: Double = 20,
        maxSpacing: Double = 40,
        minIntervalMs: Double = 12,
        moveMultiplier: Double = 1.0,
        scrollMultiplier: Double = 1.0,
        includeMomentumScroll: Bool = false,
        weights: PatternWeights = PatternWeights(generic: 0.4, alignment: 0.35, levelChange: 0.25)
    ) -> TextureProfile {
        TextureProfile(
            id: "test-profile",
            name: "Test",
            subtitle: "",
            minSpacing: minSpacing,
            maxSpacing: maxSpacing,
            minIntervalMs: minIntervalMs,
            moveMultiplier: moveMultiplier,
            scrollMultiplier: scrollMultiplier,
            includeMomentumScroll: includeMomentumScroll,
            patternWeights: weights
        )
    }

    @Test
    func seededRNGProducesDeterministicSequence() {
        let profile = makeProfile()
        let backendA = MockHapticBackend()
        let backendB = MockHapticBackend()
        let clockA = TestClock()
        let clockB = TestClock()

        let engineA = HapticEngine(
            backend: backendA,
            profile: profile,
            rng: SeededRNG(seed: 42),
            now: { clockA.currentTime }
        )
        let engineB = HapticEngine(
            backend: backendB,
            profile: profile,
            rng: SeededRNG(seed: 42),
            now: { clockB.currentTime }
        )

        for _ in 0..<50 {
            clockA.advance(by: 0.02)
            clockB.advance(by: 0.02)
            let delta = InputDelta(source: .move, dx: 12, dy: 5)
            engineA.process(delta)
            engineB.process(delta)
        }

        #expect(!backendA.firedPatterns.isEmpty)
        #expect(backendA.firedPatterns == backendB.firedPatterns)
    }

    @Test
    func minimumIntervalSuppressesRapidBuzz() {
        let profile = makeProfile(minSpacing: 10, maxSpacing: 10, minIntervalMs: 12)
        let backend = MockHapticBackend()
        let clock = TestClock()
        let engine = HapticEngine(
            backend: backend,
            profile: profile,
            rng: SeededRNG(seed: 1),
            now: { clock.currentTime }
        )

        // First tap fires.
        engine.process(InputDelta(source: .move, dx: 15, dy: 0))
        #expect(backend.firedPatterns.count == 1)

        // 5 ms later (< 12 ms): should be suppressed even though distance exceeds threshold.
        clock.advance(by: 0.005)
        engine.process(InputDelta(source: .move, dx: 20, dy: 0))
        #expect(backend.firedPatterns.count == 1)

        // Another 10 ms later (total 15 ms >= 12 ms): should fire.
        clock.advance(by: 0.010)
        engine.process(InputDelta(source: .move, dx: 15, dy: 0))
        #expect(backend.firedPatterns.count == 2)
    }

    @Test
    func pauseResetClearsAccumulatedDistance() {
        let profile = makeProfile(minSpacing: 20, maxSpacing: 20, minIntervalMs: 12)
        let backend = MockHapticBackend()
        let clock = TestClock()
        let engine = HapticEngine(
            backend: backend,
            profile: profile,
            rng: SeededRNG(seed: 7),
            now: { clock.currentTime }
        )

        // Accumulate 18 (< 20 threshold).
        engine.process(InputDelta(source: .move, dx: 18, dy: 0))
        #expect(backend.firedPatterns.isEmpty)

        // Pause longer than 150 ms -> accumulator resets.
        clock.advance(by: 0.20)
        engine.process(InputDelta(source: .move, dx: 5, dy: 0))
        #expect(backend.firedPatterns.isEmpty)

        // Remaining 15 reaches 20 total after reset -> fires now.
        clock.advance(by: 0.02)
        engine.process(InputDelta(source: .move, dx: 15, dy: 0))
        #expect(backend.firedPatterns.count == 1)
    }

    @Test
    func patternWeightsAreRespected() {
        let alignmentOnly = makeProfile(
            minSpacing: 10,
            maxSpacing: 10,
            minIntervalMs: 0,
            weights: PatternWeights(generic: 0, alignment: 1.0, levelChange: 0)
        )
        let backend = MockHapticBackend()
        let clock = TestClock()
        let engine = HapticEngine(
            backend: backend,
            profile: alignmentOnly,
            rng: SeededRNG(seed: 99),
            now: { clock.currentTime }
        )

        for _ in 0..<20 {
            clock.advance(by: 0.02)
            engine.process(InputDelta(source: .move, dx: 12, dy: 0))
        }

        #expect(backend.firedPatterns.count == 20)
        #expect(backend.firedPatterns.allSatisfy { $0 == .alignment })
    }

    @Test
    func momentumScrollRespectsProfileSetting() {
        let noMomentum = makeProfile(minSpacing: 10, maxSpacing: 10, includeMomentumScroll: false)
        let backend = MockHapticBackend()
        let clock = TestClock()
        let engine = HapticEngine(
            backend: backend,
            profile: noMomentum,
            rng: SeededRNG(seed: 3),
            now: { clock.currentTime }
        )

        engine.process(InputDelta(source: .scroll, dx: 0, dy: 20, isMomentum: true))
        #expect(backend.firedPatterns.isEmpty)

        let allowMomentum = makeProfile(minSpacing: 10, maxSpacing: 10, includeMomentumScroll: true)
        engine.update(profile: allowMomentum, sensitivity: 1.0)
        clock.advance(by: 0.02)
        engine.process(InputDelta(source: .scroll, dx: 0, dy: 20, isMomentum: true))
        #expect(backend.firedPatterns.count == 1)
    }

    @Test
    func higherSensitivityProducesMoreFrequentTaps() {
        let profile = makeProfile(minSpacing: 40, maxSpacing: 40, minIntervalMs: 0)

        let lowBackend = MockHapticBackend()
        let lowClock = TestClock()
        let lowEngine = HapticEngine(
            backend: lowBackend,
            profile: profile,
            sensitivity: 0.5,
            rng: SeededRNG(seed: 5),
            now: { lowClock.currentTime }
        )

        let highBackend = MockHapticBackend()
        let highClock = TestClock()
        let highEngine = HapticEngine(
            backend: highBackend,
            profile: profile,
            sensitivity: 2.0,
            rng: SeededRNG(seed: 5),
            now: { highClock.currentTime }
        )

        for _ in 0..<20 {
            lowClock.advance(by: 0.02)
            highClock.advance(by: 0.02)
            let delta = InputDelta(source: .move, dx: 10, dy: 0)
            lowEngine.process(delta)
            highEngine.process(delta)
        }

        #expect(highBackend.firedPatterns.count > lowBackend.firedPatterns.count)
    }

    @Test
    func bundledProfilesJSONLoadsExpectedProfiles() throws {
        let profiles = try ProfileLoader.loadProfiles(from: .main)
        let ids = Set(profiles.map(\.id))

        #expect(ids.contains("fine-gravel"))
        #expect(ids.contains("river-pebbles"))
        #expect(ids.contains("large-stones"))
        #expect(profiles.allSatisfy { $0.minIntervalMs >= 10 })
    }
}
