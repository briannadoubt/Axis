import Foundation

public struct HapticPattern: Codable, Hashable, Sendable {
    public enum Style: String, Codable, Sendable {
        case pulse
        case impact
        case loop
        case custom
    }

    public var identifier: String
    public var style: Style
    public var intensity: Double
    public var duration: TimeInterval
    public var repeats: Bool

    public init(identifier: String, style: Style, intensity: Double, duration: TimeInterval, repeats: Bool = false) {
        self.identifier = identifier
        self.style = style
        self.intensity = intensity
        self.duration = duration
        self.repeats = repeats
    }
}

public struct HapticDeviceDescriptor: Hashable, Codable, Sendable {
    public var identifier: String
    public var kind: String
    public var metadata: [String: String]

    public init(identifier: String, kind: String, metadata: [String: String] = [:]) {
        self.identifier = identifier
        self.kind = kind
        self.metadata = metadata
    }
}

public enum HapticsError: Error, LocalizedError {
    case patternNotFound(String)
    case driverUnavailable
    case noDeviceAvailable

    public var errorDescription: String? {
        switch self {
        case let .patternNotFound(identifier):
            return "No haptic pattern registered for identifier \(identifier)."
        case .driverUnavailable:
            return "No haptics driver has been configured."
        case .noDeviceAvailable:
            return "No haptic-capable device is currently available."
        }
    }
}

public protocol HapticsDriver: Sendable {
    func prepare() async throws
    func play(pattern: HapticPattern, on device: HapticDeviceDescriptor?) async throws
    func stop(pattern identifier: String?, on device: HapticDeviceDescriptor?) async throws
}

public actor HapticsManager {
    public static let shared = HapticsManager()

    private var driver: (any HapticsDriver)?
    private var patterns: [String: HapticPattern] = [:]

    public init(driver: (any HapticsDriver)? = nil) {
        self.driver = driver
    }

    public func useDriver(_ driver: any HapticsDriver) async throws {
        self.driver = driver
        try await driver.prepare()
    }

    public func register(_ pattern: HapticPattern) {
        patterns[pattern.identifier] = pattern
    }

    public func register(fromJSON data: Data, decoder: JSONDecoder = JSONDecoder()) throws {
        let payload = try decoder.decode([String: HapticPattern].self, from: data)
        for pattern in payload.values {
            register(pattern)
        }
    }

    public func play(_ identifier: String, on device: HapticDeviceDescriptor? = nil) async throws {
        guard let pattern = patterns[identifier] else {
            throw HapticsError.patternNotFound(identifier)
        }
        guard let driver else { throw HapticsError.driverUnavailable }
        try await driver.play(pattern: pattern, on: device)
    }

    public func stop(_ identifier: String? = nil, on device: HapticDeviceDescriptor? = nil) async throws {
        guard let driver else { throw HapticsError.driverUnavailable }
        try await driver.stop(pattern: identifier, on: device)
    }
}

public struct NoOpHapticsDriver: HapticsDriver {
    public init() {}
    public func prepare() async throws {}
    public func play(pattern: HapticPattern, on device: HapticDeviceDescriptor?) async throws {}
    public func stop(pattern identifier: String?, on device: HapticDeviceDescriptor?) async throws {}
}

#if canImport(GameController)
import GameController

public final class GameControllerHapticsDriver: HapticsDriver {
    public init() {}

    public func prepare() async throws {
        if GCController.controllers().isEmpty {
            GCController.startWirelessControllerDiscovery(completionHandler: nil)
        }
    }

    public func play(pattern: HapticPattern, on device: HapticDeviceDescriptor?) async throws {
        guard let controller = resolveController(using: device) else {
            throw HapticsError.noDeviceAvailable
        }
        #if canImport(CoreHaptics)
        if let haptics = controller.haptics, let locality = haptics.supportedLocalities.first,
           let engine = haptics.createEngine(withLocality: locality) {
            try await engine.start()
            let chPattern = try HapticPatternTranslator.makePattern(from: pattern)
            let player = try engine.makePlayer(with: chPattern)
            try player.start(atTime: 0)
            if !pattern.repeats {
                try await Task.sleep(nanoseconds: UInt64(pattern.duration * 1_000_000_000))
                try? player.stop(atTime: 0)
                try await engine.stop()
            }
            return
        }
        #endif
        throw HapticsError.noDeviceAvailable
    }

    public func stop(pattern identifier: String?, on device: HapticDeviceDescriptor?) async throws {
        _ = resolveController(using: device)
    }

    private func resolveController(using descriptor: HapticDeviceDescriptor?) -> GCController? {
        let controllers = GCController.controllers()
        guard let descriptor else { return controllers.first }
        return controllers.first { controller in
            controller.vendorName == descriptor.identifier || controller.playerIndex.rawValue.description == descriptor.identifier
        }
    }
}

extension GameControllerHapticsDriver: @unchecked Sendable {}
#endif

#if canImport(CoreHaptics)
import CoreHaptics

public final class CoreHapticsDriver: NSObject, HapticsDriver {
    private var engine: CHHapticEngine?

    public func prepare() async throws {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        if engine == nil {
            engine = try CHHapticEngine()
        }
        if let engine {
            try await engine.start()
        }
    }

    public func play(pattern: HapticPattern, on device: HapticDeviceDescriptor?) async throws {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        if engine == nil {
            try await prepare()
        }
        guard let engine else { return }
        let hapticPattern = try HapticPatternTranslator.makePattern(from: pattern)
        let player = try engine.makePlayer(with: hapticPattern)
        try player.start(atTime: 0)
        if !pattern.repeats {
            try await Task.sleep(nanoseconds: UInt64(pattern.duration * 1_000_000_000))
            try player.stop(atTime: 0)
        }
    }

    public func stop(pattern identifier: String?, on device: HapticDeviceDescriptor?) async throws {
        guard let engine else { return }
        try await engine.stop()
        self.engine = nil
    }
}

extension CoreHapticsDriver: @unchecked Sendable {}
#endif
