import AxisCore

@resultBuilder
public enum InputBindingsBuilder<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public static func buildBlock(_ components: [InputBinding<Action, Axis>]...) -> [InputBinding<Action, Axis>] { components.flatMap { $0 } }
    public static func buildArray(_ components: [[InputBinding<Action, Axis>]]) -> [InputBinding<Action, Axis>] { components.flatMap { $0 } }
    public static func buildOptional(_ component: [InputBinding<Action, Axis>]?) -> [InputBinding<Action, Axis>] { component ?? [] }
    public static func buildEither(first component: [InputBinding<Action, Axis>]) -> [InputBinding<Action, Axis>] { component }
    public static func buildEither(second component: [InputBinding<Action, Axis>]) -> [InputBinding<Action, Axis>] { component }
    public static func buildExpression(_ expression: InputBinding<Action, Axis>) -> [InputBinding<Action, Axis>] { [expression] }
    public static func buildExpression(_ expression: [InputBinding<Action, Axis>]) -> [InputBinding<Action, Axis>] { expression }
}

@resultBuilder
public enum InputLayersBuilder<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public static func buildBlock(_ components: [InputLayer<Action, Axis>]...) -> [InputLayer<Action, Axis>] { components.flatMap { $0 } }
    public static func buildArray(_ components: [[InputLayer<Action, Axis>]]) -> [InputLayer<Action, Axis>] { components.flatMap { $0 } }
    public static func buildOptional(_ component: [InputLayer<Action, Axis>]? ) -> [InputLayer<Action, Axis>] { component ?? [] }
    public static func buildEither(first component: [InputLayer<Action, Axis>]) -> [InputLayer<Action, Axis>] { component }
    public static func buildEither(second component: [InputLayer<Action, Axis>]) -> [InputLayer<Action, Axis>] { component }
    public static func buildExpression(_ expression: InputLayer<Action, Axis>) -> [InputLayer<Action, Axis>] { [expression] }
}

public struct InputMapDSL<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public static func map(@InputLayersBuilder<Action, Axis> _ builder: () -> [InputLayer<Action, Axis>]) -> InputMap<Action, Axis> {
        InputMap(layers: builder())
    }

    public static func layer(
        name: String,
        priority: Int = 0,
        isEnabled: Bool = true,
        @InputBindingsBuilder<Action, Axis> _ builder: () -> [InputBinding<Action, Axis>]
    ) -> InputLayer<Action, Axis> {
        InputLayer(name: name, priority: priority, isEnabled: isEnabled, bindings: builder())
    }

    public static func binding(
        trigger: InputTrigger,
        target: InputBinding<Action, Axis>.Target,
        axisResponse: AxisResponse? = nil,
        consumesInput: Bool = false
    ) -> InputBinding<Action, Axis> {
        InputBinding(trigger: trigger, target: target, axisResponse: axisResponse, consumesInput: consumesInput)
    }
}
