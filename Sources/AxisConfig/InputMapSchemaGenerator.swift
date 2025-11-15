import Foundation

public enum InputMapSchemaGenerator {
    public static func makeSchema(prettyPrinted: Bool = true) throws -> Data {
        let schema: [String: Any] = [
            "$schema": "https://json-schema.org/draft/2020-12/schema",
            "title": "Axis Input Map",
            "type": "object",
            "required": ["layers"],
            "properties": [
                "metadata": metadataSchema(),
                "layers": [
                    "type": "array",
                    "items": layerSchema()
                ]
            ]
        ]
        let options: JSONSerialization.WritingOptions = prettyPrinted ? [.prettyPrinted, .sortedKeys] : [.sortedKeys]
        return try JSONSerialization.data(withJSONObject: schema, options: options)
    }

    private static func metadataSchema() -> [String: Any] {
        [
            "type": "object",
            "properties": [
                "name": ["type": "string"],
                "version": ["type": "integer"],
                "platform": ["type": ["string", "null"]],
                "author": ["type": ["string", "null"]]
            ]
        ]
    }

    private static func layerSchema() -> [String: Any] {
        [
            "type": "object",
            "required": ["name", "priority", "isEnabled", "bindings"],
            "properties": [
                "name": ["type": "string"],
                "priority": ["type": "integer"],
                "isEnabled": ["type": "boolean"],
                "bindings": [
                    "type": "array",
                    "items": bindingSchema()
                ]
            ]
        ]
    }

    private static func bindingSchema() -> [String: Any] {
        [
            "type": "object",
            "required": ["trigger", "target", "consumesInput"],
            "properties": [
                "trigger": triggerSchema(),
                "target": targetSchema(),
                "axisResponse": axisResponseSchema(),
                "consumesInput": ["type": "boolean"]
            ]
        ]
    }

    private static func triggerSchema() -> [String: Any] {
        [
            "type": "object",
            "required": ["element", "kind", "threshold", "comparison", "modifiers"],
            "properties": [
                "element": deviceElementSchema(),
                "kind": ["enum": ["button", "axis", "gesture", "custom"]],
                "threshold": ["type": "number"],
                "comparison": ["enum": ["greaterThanOrEqual", "lessThanOrEqual"]],
                "modifiers": [
                    "type": "array",
                    "items": deviceElementSchema()
                ]
            ]
        ]
    }

    private static func deviceElementSchema() -> [String: Any] {
        [
            "type": "object",
            "required": ["device", "element"],
            "properties": [
                "device": ["type": "string"],
                "element": ["type": "string"]
            ]
        ]
    }

    private static func targetSchema() -> [String: Any] {
        [
            "type": "object",
            "required": ["type", "value"],
            "properties": [
                "type": ["enum": ["action", "axis"]],
                "value": ["type": "string"]
            ]
        ]
    }

    private static func axisResponseSchema() -> [String: Any] {
        [
            "type": ["object", "null"],
            "properties": [
                "scale": ["type": "number"],
                "deadzone": ["type": "number"],
                "invert": ["type": "boolean"],
                "curve": ["enum": ["linear", "squared", "cubed"]],
                "smoothing": ["type": "number"]
            ]
        ]
    }
}
