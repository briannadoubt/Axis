#if canImport(CoreHaptics)
import CoreHaptics

struct HapticPatternTranslator {
    static func makePattern(from pattern: HapticPattern) throws -> CHHapticPattern {
        let events = makeEvents(from: pattern)
        return try CHHapticPattern(events: events, parameters: [])
    }

    static func makeEvents(from pattern: HapticPattern) -> [CHHapticEvent] {
        let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(pattern.intensity))
        let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(pattern.intensity))
        let duration = max(pattern.duration, 0.01)
        switch pattern.style {
        case .pulse, .impact:
            return [CHHapticEvent(eventType: .hapticTransient, parameters: [intensity, sharpness], relativeTime: 0)]
        case .loop, .custom:
            return [CHHapticEvent(eventType: .hapticContinuous, parameters: [intensity, sharpness], relativeTime: 0, duration: duration)]
        }
    }
}
#endif
