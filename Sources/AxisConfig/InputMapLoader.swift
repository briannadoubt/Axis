import Foundation
import AxisCore

public enum InputMapLoaderError: Error, LocalizedError {
    case resourceNotFound(String)
    case validationFailed([InputMapValidationIssue])

    public var errorDescription: String? {
        switch self {
        case let .resourceNotFound(name):
            return "Input map resource named \(name) could not be located in the provided bundle."
        case let .validationFailed(issues):
            let summary = issues.map { $0.description }.joined(separator: "; ")
            return "Input map validation failed: \(summary)"
        }
    }
}

/// Loads JSON `InputMapDocument`s from bundles, validates them, and decodes them to strongly typed ``AxisCore/InputMap`` instances.
///
/// Most apps call ``loadValidated(resource:actionResolver:axisResolver:treatWarningsAsErrors:)`` to read one of the packaged defaults
/// and translate string identifiers into their own action/axis enums.
public struct InputMapLoader<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public struct Configuration {
        public var bundle: Bundle
        public var fileExtension: String
        public var decoder: JSONDecoder

        public init(bundle: Bundle? = nil, fileExtension: String = "json", decoder: JSONDecoder = JSONDecoder()) {
            #if SWIFT_PACKAGE
            self.bundle = bundle ?? Bundle.module
            #else
            self.bundle = bundle ?? .main
            #endif
            self.fileExtension = fileExtension
            self.decoder = decoder
        }
    }

    private let configuration: Configuration

    public init(configuration: Configuration = .init()) {
        self.configuration = configuration
    }

    public func load(
        resource name: String,
        actionResolver: (String) -> Action?,
        axisResolver: (String) -> Axis?
    ) throws -> InputMap<Action, Axis> {
        let data = try data(forResource: name)
        return try InputMapCodec.decode(
            from: data,
            actionResolver: actionResolver,
            axisResolver: axisResolver,
            decoder: configuration.decoder
        )
    }

    public func loadValidated(
        resource name: String,
        actionResolver: (String) -> Action?,
        axisResolver: (String) -> Axis?,
        treatWarningsAsErrors: Bool = false
    ) throws -> (map: InputMap<Action, Axis>, issues: [InputMapValidationIssue]) {
        let document = try document(named: name)
        let issues = InputMapValidator.validate(document: document)
        if issues.contains(where: { issue in
            issue.severity == .error || (treatWarningsAsErrors && issue.severity == .warning)
        }) {
            throw InputMapLoaderError.validationFailed(issues)
        }
        let map = try InputMapCodec.decode(
            document: document,
            actionResolver: actionResolver,
            axisResolver: axisResolver
        )
        return (map, issues)
    }

    public func document(named name: String) throws -> InputMapDocument {
        let data = try data(forResource: name)
        return try configuration.decoder.decode(InputMapDocument.self, from: data)
    }

    private func data(forResource name: String) throws -> Data {
        guard let url = configuration.bundle.url(forResource: name, withExtension: configuration.fileExtension) else {
            throw InputMapLoaderError.resourceNotFound(name)
        }
        return try Data(contentsOf: url)
    }
}

public enum AxisConfigResources {
    public static let keyboard = "KeyboardDefault"
    public static let gamepad = "GamepadDefault"
    public static let tvRemote = "TVRemoteDefault"
    public static let allDefaults = [keyboard, gamepad, tvRemote]

    /// Returns an `InputMapDocument` built via the AxisMapDSL builder for quick experimentation.
    public static func dslSampleDocument() -> InputMapDocument {
        AxisConfigSampleMaps.firstPersonSampleDocument()
    }
}
