import Foundation
import AxisCore
import AxisConfig

enum DemoAction: String, CaseIterable, GameActionProtocol {
    case jump
    case attack
    case dash
    case menu
}

enum DemoAxis: String, CaseIterable, AxisIDProtocol {
    case moveX
    case moveY
    case lookX
    case lookY
}

do {
    let loader = InputMapLoader<DemoAction, DemoAxis>()
    let (keyboardMap, issues) = try loader.loadValidated(
        resource: AxisConfigResources.keyboard,
        actionResolver: { DemoAction(rawValue: $0) },
        axisResolver: { DemoAxis(rawValue: $0) }
    )

    for warning in issues where warning.severity == .warning {
        print("[AxisDemo] warning: \(warning)")
    }

    let runtimeLayer = InputLayer<DemoAction, DemoAxis>(
        name: "runtime_overrides",
        priority: 200,
        bindings: [
            InputBinding(
                trigger: InputTrigger(element: .controllerButton(.south), kind: .button),
                target: .action(.dash)
            )
        ]
    )

    var mergedMap = keyboardMap
    mergedMap.layers.append(runtimeLayer)

    let validationIssues = InputMapValidator.validate(
        map: mergedMap,
        requiredActions: [.jump, .attack],
        requiredAxes: [.moveX, .moveY, .lookX, .lookY]
    )

    if validationIssues.isEmpty {
        print("[AxisDemo] merged map validated successfully.")
    } else {
        for issue in validationIssues {
            print("[AxisDemo] validation issue: \(issue)")
        }
    }

    let router = InputRouter<DemoAction, DemoAxis>(map: mergedMap)

    router.enqueue(.keyboard(.space, pressed: true))
    router.enqueue(.keyboard(.d, pressed: true))
    router.enqueue(.mouseAxis(.pointerDeltaX, value: 0.25))

    let snapshot = router.update(deltaTime: 1 / 60)
    print("Jump pressed?", snapshot.isPressed(.jump))
    print("Move X value", snapshot.value(for: .moveX))
    print("Look X delta", snapshot.value(for: .lookX))

    if let data = try? InputMapCodec<DemoAction, DemoAxis>.encode(map: mergedMap) {
        print("Serialized mapping:\n\(String(data: data, encoding: .utf8) ?? "")")
    }
} catch {
    fputs("[AxisDemo] failed: \(error)\n", stderr)
}
