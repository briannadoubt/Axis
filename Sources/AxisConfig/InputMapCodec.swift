import Foundation
import AxisCore

public struct InputMapDocument: Codable, Sendable {
    public struct Metadata: Codable, Sendable {
        public var name: String
        public var version: Int
        public var platform: String?
        public var author: String?

        public init(name: String = "Default", version: Int = 1, platform: String? = nil, author: String? = nil) {
            self.name = name
            self.version = version
            self.platform = platform
            self.author = author
        }
    }

    public struct Layer: Codable, Sendable {
        public var name: String
        public var priority: Int
        public var isEnabled: Bool
        public var bindings: [Binding]

        public init(name: String, priority: Int, isEnabled: Bool, bindings: [Binding]) {
            self.name = name
            self.priority = priority
            self.isEnabled = isEnabled
            self.bindings = bindings
        }
    }

    public struct Binding: Codable, Sendable {
        public var trigger: InputTrigger
        public var target: Target
        public var axisResponse: AxisResponse?
        public var consumesInput: Bool

        public init(trigger: InputTrigger, target: Target, axisResponse: AxisResponse?, consumesInput: Bool) {
            self.trigger = trigger
            self.target = target
            self.axisResponse = axisResponse
            self.consumesInput = consumesInput
        }
    }

    public enum Target: Codable, Sendable {
        case action(String)
        case axis(String)

        private enum CodingKeys: String, CodingKey {
            case type
            case value
        }

        private enum TargetType: String, Codable {
            case action
            case axis
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let type = try container.decode(TargetType.self, forKey: .type)
            let value = try container.decode(String.self, forKey: .value)
            switch type {
            case .action:
                self = .action(value)
            case .axis:
                self = .axis(value)
            }
        }

        public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case let .action(identifier):
                try container.encode(TargetType.action, forKey: .type)
                try container.encode(identifier, forKey: .value)
            case let .axis(identifier):
                try container.encode(TargetType.axis, forKey: .type)
                try container.encode(identifier, forKey: .value)
            }
        }
    }

    public var metadata: Metadata
    public var layers: [Layer]

    public init(metadata: Metadata = .init(), layers: [Layer]) {
        self.metadata = metadata
        self.layers = layers
    }
}

public enum InputMapDocumentError: Error, LocalizedError {
    case unknownAction(String)
    case unknownAxis(String)
    case emptyDocument

    public var errorDescription: String? {
        switch self {
        case let .unknownAction(identifier):
            return "Unknown action identifier: \(identifier)"
        case let .unknownAxis(identifier):
            return "Unknown axis identifier: \(identifier)"
        case .emptyDocument:
            return "Input map document does not contain any layers."
        }
    }
}

public enum InputMapCodec<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public static func decode(
        from data: Data,
        actionResolver: (String) -> Action?,
        axisResolver: (String) -> Axis?,
        decoder: JSONDecoder = JSONDecoder()
    ) throws -> InputMap<Action, Axis> {
        let document = try decoder.decode(InputMapDocument.self, from: data)
        return try decode(document: document, actionResolver: actionResolver, axisResolver: axisResolver)
    }

    public static func decode(
        document: InputMapDocument,
        actionResolver: (String) -> Action?,
        axisResolver: (String) -> Axis?
    ) throws -> InputMap<Action, Axis> {
        guard !document.layers.isEmpty else {
            throw InputMapDocumentError.emptyDocument
        }

        var layers: [InputLayer<Action, Axis>] = []
        for layer in document.layers {
            var bindings: [InputBinding<Action, Axis>] = []
            for binding in layer.bindings {
                switch binding.target {
                case let .action(identifier):
                    guard let action = actionResolver(identifier) else {
                        throw InputMapDocumentError.unknownAction(identifier)
                    }
                    bindings.append(InputBinding(
                        trigger: binding.trigger,
                        target: .action(action),
                        axisResponse: nil,
                        consumesInput: binding.consumesInput
                    ))
                case let .axis(identifier):
                    guard let axis = axisResolver(identifier) else {
                        throw InputMapDocumentError.unknownAxis(identifier)
                    }
                    bindings.append(InputBinding(
                        trigger: binding.trigger,
                        target: .axis(axis),
                        axisResponse: binding.axisResponse,
                        consumesInput: binding.consumesInput
                    ))
                }
            }
            layers.append(InputLayer(name: layer.name, priority: layer.priority, isEnabled: layer.isEnabled, bindings: bindings))
        }
        return InputMap(layers: layers)
    }

    public static func encode(
        map: InputMap<Action, Axis>,
        metadata: InputMapDocument.Metadata = .init(),
        encoder: JSONEncoder = JSONEncoder()
    ) throws -> Data {
        let document = encodeToDocument(map: map, metadata: metadata)
        encoder.outputFormatting.insert(.prettyPrinted)
        return try encoder.encode(document)
    }

    public static func encodeToDocument(
        map: InputMap<Action, Axis>,
        metadata: InputMapDocument.Metadata = .init()
    ) -> InputMapDocument {
        let layers = map.layers.map { layer in
            InputMapDocument.Layer(
                name: layer.name,
                priority: layer.priority,
                isEnabled: layer.isEnabled,
                bindings: layer.bindings.map { binding in
                    let target: InputMapDocument.Target
                    switch binding.target {
                    case let .action(action):
                        target = .action(action.identifier)
                    case let .axis(axis):
                        target = .axis(axis.identifier)
                    }
                    return InputMapDocument.Binding(
                        trigger: binding.trigger,
                        target: target,
                        axisResponse: binding.axisResponse,
                        consumesInput: binding.consumesInput
                    )
                }
            )
        }
        return InputMapDocument(metadata: metadata, layers: layers)
    }
}
