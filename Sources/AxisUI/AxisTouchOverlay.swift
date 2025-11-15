#if canImport(SwiftUI)
import SwiftUI
import AxisCore
import AxisAdapters

public struct AxisTouchOverlayContext: @unchecked Sendable {
    let pressHandler: (String, Bool, Double) -> Void
    let axisHandler: (String, Double) -> Void

    public func sendButton(_ identifier: String, pressed: Bool, value: Double = 1) {
        pressHandler(identifier, pressed, value)
    }

    public func sendAxis(_ identifier: String, value: Double) {
        axisHandler(identifier, value)
    }
}

private struct AxisTouchOverlayContextKey: EnvironmentKey {
    static let defaultValue: AxisTouchOverlayContext? = nil
}

public extension EnvironmentValues {
    var axisTouchOverlayContext: AxisTouchOverlayContext? {
        get { self[AxisTouchOverlayContextKey.self] }
        set { self[AxisTouchOverlayContextKey.self] = newValue }
    }
}

private final class AxisTouchOverlayBox<Action, Axis>: ObservableObject where Action: GameActionProtocol, Axis: AxisIDProtocol {
    let adapter: TouchOverlayAdapter<Action, Axis>

    init(router: InputRouter<Action, Axis>, overlayID: String) {
        adapter = TouchOverlayAdapter(router: router, overlayID: overlayID)
    }
}

public struct AxisTouchOverlayModifier<Action, Axis>: ViewModifier where Action: GameActionProtocol, Axis: AxisIDProtocol {
    @StateObject private var box: AxisTouchOverlayBox<Action, Axis>

    public init(router: InputRouter<Action, Axis>, overlayID: String) {
        _box = StateObject(wrappedValue: AxisTouchOverlayBox(router: router, overlayID: overlayID))
    }

    public func body(content: Content) -> some View {
        let adapter = box.adapter
        return content.environment(
            \.axisTouchOverlayContext,
            AxisTouchOverlayContext(
                pressHandler: { identifier, pressed, value in
                    adapter.pressButton(identifier, pressed: pressed, value: value)
                },
                axisHandler: { identifier, value in
                    adapter.updateAxis(identifier, value: value)
                }
            )
        )
    }
}

public extension View {
    func axisTouchOverlay<Action, Axis>(
        id: String = "default",
        router: InputRouter<Action, Axis>
    ) -> some View where Action: GameActionProtocol, Axis: AxisIDProtocol {
        modifier(AxisTouchOverlayModifier(router: router, overlayID: id))
    }
}

public struct AxisTouchButton<Label>: View where Label: View {
    private let identifier: String
    private let value: Double
    private let label: () -> Label
    @Environment(\.axisTouchOverlayContext) private var context
    @State private var isPressed = false

    public init(identifier: String, value: Double = 1, @ViewBuilder label: @escaping () -> Label) {
        self.identifier = identifier
        self.value = value
        self.label = label
    }

    public var body: some View {
        label()
            .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in update(true) }.onEnded { _ in update(false) })
            .onDisappear { update(false) }
    }

    private func update(_ pressed: Bool) {
        guard pressed != isPressed else { return }
        isPressed = pressed
        context?.sendButton(identifier, pressed: pressed, value: value)
    }
}

public struct AxisTouchPad<Content>: View where Content: View {
    private let axisX: String
    private let axisY: String
    private let label: () -> Content
    @Environment(\.axisTouchOverlayContext) private var context
    @GestureState private var dragTranslation: CGSize = .zero

    public init(axisX: String, axisY: String, @ViewBuilder label: @escaping () -> Content) {
        self.axisX = axisX
        self.axisY = axisY
        self.label = label
    }

    public var body: some View {
        label()
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($dragTranslation) { value, state, _ in
                        state = value.translation
                        send(value.translation)
                    }
                    .onEnded { _ in
                        send(.zero)
                    }
            )
    }

    private func send(_ translation: CGSize) {
        guard let context else { return }
        let maxDistance: CGFloat = 60
        let clampedX = max(-maxDistance, min(maxDistance, translation.width)) / maxDistance
        let clampedY = max(-maxDistance, min(maxDistance, translation.height)) / maxDistance
        context.sendAxis(axisX, value: Double(clampedX))
        context.sendAxis(axisY, value: Double(-clampedY))
    }
}
#endif
