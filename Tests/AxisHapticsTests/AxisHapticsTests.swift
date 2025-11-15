import Testing
@testable import AxisHaptics

@Suite struct HapticsManagerErrorTests {
    @Test func missingPatternThrows() async throws {
        let manager = HapticsManager()
        do {
            try await manager.play("missing")
            Issue.record("Expected to throw when pattern is missing")
        } catch {
            guard case let HapticsError.patternNotFound(identifier) = error else {
                Issue.record("Unexpected error: \(error)")
                return
            }
            #expect(identifier == "missing")
        }
    }

    @Test func driverReceivesPlayCalls() async throws {
        actor Driver: HapticsDriver {
            var playedPatterns: [String] = []
            func prepare() async throws {}
            func play(pattern: HapticPattern, on device: HapticDeviceDescriptor?) async throws {
                playedPatterns.append(pattern.identifier)
            }
            func stop(pattern identifier: String?, on device: HapticDeviceDescriptor?) async throws {}
        }

        let driver = Driver()
        let manager = HapticsManager()
        try await manager.useDriver(driver)
        await manager.register(HapticPattern(identifier: "test", style: .impact, intensity: 1, duration: 0.1))
        try await manager.play("test")
        let recorded = await driver.playedPatterns
        #expect(recorded == ["test"])
    }
}
