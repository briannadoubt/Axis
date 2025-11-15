import Foundation
import AxisCore

public struct InputMapValidationIssue: Sendable, CustomStringConvertible {
    public enum Severity: String, Sendable {
        case warning
        case error
    }

    public let layerName: String?
    public let message: String
    public let severity: Severity

    public init(layerName: String? = nil, message: String, severity: Severity) {
        self.layerName = layerName
        self.message = message
        self.severity = severity
    }

    public var description: String {
        if let layerName {
            return "[\(severity.rawValue.uppercased())] [Layer: \(layerName)] \(message)"
        }
        return "[\(severity.rawValue.uppercased())] \(message)"
    }
}

public enum InputMapValidator {
    public static func validate(document: InputMapDocument) -> [InputMapValidationIssue] {
        var issues: [InputMapValidationIssue] = []
        if document.layers.isEmpty {
            issues.append(InputMapValidationIssue(message: "Input map does not declare any layers.", severity: .error))
            return issues
        }

        for layer in document.layers {
            if layer.bindings.isEmpty {
                issues.append(InputMapValidationIssue(layerName: layer.name, message: "Layer has no bindings.", severity: .warning))
            }
        }
        return issues
    }

    public static func validate<Action, Axis>(
        map: InputMap<Action, Axis>,
        requiredActions: Set<Action> = [],
        requiredAxes: Set<Axis> = []
    ) -> [InputMapValidationIssue] where Action: GameActionProtocol, Axis: AxisIDProtocol {
        var issues: [InputMapValidationIssue] = []

        let boundActions = map.actionIdentifiers
        let boundAxes = map.axisIdentifiers

        let missingActions = requiredActions.subtracting(boundActions)
        if !missingActions.isEmpty {
            issues.append(InputMapValidationIssue(
                message: "Missing bindings for actions: \(missingActions.map { $0.identifier }.joined(separator: ", ")).",
                severity: .error
            ))
        }

        let missingAxes = requiredAxes.subtracting(boundAxes)
        if !missingAxes.isEmpty {
            issues.append(InputMapValidationIssue(
                message: "Missing bindings for axes: \(missingAxes.map { $0.identifier }.joined(separator: ", ")).",
                severity: .error
            ))
        }

        return issues
    }
}
