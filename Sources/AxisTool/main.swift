import Foundation
import AxisConfig

@main
struct AxisTool {
    static func main() throws {
        var args = CommandLine.arguments.dropFirst()
        guard let command = args.first else {
            printUsage()
            return
        }
        args = args.dropFirst()
        switch command {
        case "validate":
            guard let path = args.first else {
                print("Missing path for validate command")
                exit(1)
            }
            try runValidate(path: path)
        case "merge":
            guard args.count >= 2 else {
                print("Usage: swift run AxisTool merge <base.json> <override.json>")
                exit(1)
            }
            try runMerge(basePath: args[0], overridePath: args[1])
        case "diff":
            guard args.count >= 2 else {
                print("Usage: swift run AxisTool diff <lhs.json> <rhs.json>")
                exit(1)
            }
            try runDiff(lhsPath: args[0], rhsPath: args[1])
        case "explain":
            guard let path = args.first else {
                print("Usage: swift run AxisTool explain <file>")
                exit(1)
            }
            try runExplain(path: path)
        case "schema":
            var outputPath: String?
            if let flagIndex = args.firstIndex(of: "--output"), args.indices.contains(args.index(after: flagIndex)) {
                outputPath = String(args[args.index(after: flagIndex)])
            }
            try runSchema(outputPath: outputPath)
        case "stats":
            guard let path = args.first else {
                print("Usage: swift run AxisTool stats <file> [--details] [--json]")
                exit(1)
            }
            let detailed = args.contains("--details")
            let jsonOutput = args.contains("--json")
            try runStats(path: path, detailed: detailed, jsonOutput: jsonOutput)
        case "help", "--help", "-h":
            printUsage()
        default:
            print("Unknown command: \(command)\n")
            printUsage()
            exit(1)
        }
    }

    private static func runValidate(path: String) throws {
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        let document = try JSONDecoder().decode(InputMapDocument.self, from: data)
        let issues = InputMapValidator.validate(document: document)
        if issues.isEmpty {
            print("✅ \(path) passed validation")
        } else {
            for issue in issues {
                print(issue.description)
            }
            if issues.contains(where: { $0.severity == .error }) {
                exit(2)
            }
        }
    }

    private static func runMerge(basePath: String, overridePath: String) throws {
        let decoder = JSONDecoder()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let base = try decoder.decode(InputMapDocument.self, from: Data(contentsOf: URL(fileURLWithPath: basePath)))
        let overrideDoc = try decoder.decode(InputMapDocument.self, from: Data(contentsOf: URL(fileURLWithPath: overridePath)))
        var merged = base
        merged.layers.append(contentsOf: overrideDoc.layers)
        let data = try encoder.encode(merged)
        if let string = String(data: data, encoding: .utf8) {
            print(string)
        }
    }

    private static func runSchema(outputPath: String?) throws {
        let schemaData = try InputMapSchemaGenerator.makeSchema()
        if let path = outputPath {
            try schemaData.write(to: URL(fileURLWithPath: path))
            print("Wrote schema to \(path)")
        } else if let string = String(data: schemaData, encoding: .utf8) {
            print(string)
        }
    }

    private static func runStats(path: String, detailed: Bool, jsonOutput: Bool) throws {
        let decoder = JSONDecoder()
        let document = try decoder.decode(InputMapDocument.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        let layerCount = document.layers.count
        let bindingCount = document.layers.reduce(0) { $0 + $1.bindings.count }
        var actionTargets = Set<String>()
        var axisTargets = Set<String>()
        var deviceCounts: [String: Int] = [:]
        var disabledLayers = 0

        for layer in document.layers {
            if !layer.isEnabled { disabledLayers += 1 }
            for binding in layer.bindings {
                switch binding.target {
                case let .action(identifier):
                    actionTargets.insert(identifier)
                case let .axis(identifier):
                    axisTargets.insert(identifier)
                }
                let device = binding.trigger.element.device
                deviceCounts[device, default: 0] += 1
            }
        }

        if jsonOutput {
            var payload: [String: Any] = [
                "name": document.metadata.name,
                "layers": layerCount,
                "bindings": bindingCount,
                "disabledLayers": disabledLayers,
                "uniqueActions": actionTargets.count,
                "uniqueAxes": axisTargets.count,
                "devices": deviceCounts
            ]
            if detailed {
                payload["layerBreakdown"] = document.layers.map { layer in
                    [
                        "name": layer.name,
                        "priority": layer.priority,
                        "enabled": layer.isEnabled,
                        "bindings": layer.bindings.count
                    ]
                }
            }
            let data = try JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys])
            if let string = String(data: data, encoding: .utf8) {
                print(string)
            }
            return
        }

        print("Input Map: \(document.metadata.name) – \(layerCount) layer(s), \(bindingCount) binding(s)")
        if disabledLayers > 0 {
            print("  \(disabledLayers) layer(s) currently disabled")
        }
        print("  Actions: \(actionTargets.count) unique")
        print("  Axes:    \(axisTargets.count) unique")

        let topDevices = deviceCounts.sorted { lhs, rhs in
            if lhs.value == rhs.value { return lhs.key < rhs.key }
            return lhs.value > rhs.value
        }.prefix(5)
        if !topDevices.isEmpty {
            print("  Top devices:")
            for (device, count) in topDevices {
                print("    - \(device): \(count) binding(s)")
            }
        }

        if detailed {
            print("\nPer-layer breakdown:")
            for layer in document.layers {
                print("- \(layer.name) [priority: \(layer.priority)] – bindings: \(layer.bindings.count), enabled=\(layer.isEnabled)")
            }
        }
    }

    private static func runDiff(lhsPath: String, rhsPath: String) throws {
        let decoder = JSONDecoder()
        let lhs = try decoder.decode(InputMapDocument.self, from: Data(contentsOf: URL(fileURLWithPath: lhsPath)))
        let rhs = try decoder.decode(InputMapDocument.self, from: Data(contentsOf: URL(fileURLWithPath: rhsPath)))

        let lhsSigs = Set(bindingSignatures(for: lhs))
        let rhsSigs = Set(bindingSignatures(for: rhs))

        let onlyLHS = lhsSigs.subtracting(rhsSigs)
        let onlyRHS = rhsSigs.subtracting(lhsSigs)

        if onlyLHS.isEmpty && onlyRHS.isEmpty {
            print("Maps are equivalent (by layer/element/target signature).")
            return
        }

        if !onlyLHS.isEmpty {
            print("-- Only in \(lhsPath)")
            for sig in onlyLHS.sorted() {
                print("  [\(sig.layer)] \(sig.element) -> \(sig.target)")
            }
        }
        if !onlyRHS.isEmpty {
            print("-- Only in \(rhsPath)")
            for sig in onlyRHS.sorted() {
                print("  [\(sig.layer)] \(sig.element) -> \(sig.target)")
            }
        }
    }

    private static func runExplain(path: String) throws {
        let decoder = JSONDecoder()
        let document = try decoder.decode(InputMapDocument.self, from: Data(contentsOf: URL(fileURLWithPath: path)))
        print("InputMap: \(document.metadata.name) (layers: \(document.layers.count))")
        for layer in document.layers {
            print("- \(layer.name) [priority: \(layer.priority)] – \(layer.bindings.count) bindings, enabled=\(layer.isEnabled)")
        }
    }

    private static func bindingSignatures(for document: InputMapDocument) -> [BindingSignature] {
        document.layers.flatMap { layer in
            layer.bindings.map { binding in
                BindingSignature(layer: layer.name, element: binding.trigger.element.element, target: binding.target.description)
            }
        }
    }

    private static func printUsage() {
        print(
            """
            AxisTool – Input map utilities

            Commands:
              validate <file>            Validate an InputMap JSON file
              merge <base> <override>    Merge two InputMap JSON documents (prints to stdout)
              diff <lhs> <rhs>          Show binding differences between two maps
              explain <file>           Summarize layers/bindings for a map
              stats <file> [--details] [--json]  Print high-level metrics for a map (optionally JSON)
              schema [--output path]     Emit JSON schema describing InputMapDocument
            """
        )
    }
}

private struct BindingSignature: Hashable, Comparable {
    let layer: String
    let element: String
    let target: String

    static func < (lhs: BindingSignature, rhs: BindingSignature) -> Bool {
        if lhs.layer != rhs.layer { return lhs.layer < rhs.layer }
        if lhs.element != rhs.element { return lhs.element < rhs.element }
        return lhs.target < rhs.target
    }
}

private extension InputMapDocument.Target {
    var description: String {
        switch self {
        case let .action(identifier):
            return "action: \(identifier)"
        case let .axis(identifier):
            return "axis: \(identifier)"
        }
    }
}
