#if canImport(SwiftUI)
import SwiftUI
import AxisCore
import AxisUI
import AxisDebug

public struct AxisSampleView: View {
    @ObservedObject private var controller: AxisSampleController

    public init(controller: AxisSampleController) {
        self.controller = controller
    }

    public var body: some View {
        ZStack {
            SampleBackground()
            VStack(alignment: .leading, spacing: 16) {
                header
                actionList
                axisList
                Spacer()
                Text("Use hardware (keyboard/gamepad/mouse) or the on-screen HUD to drive Axis.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            AxisSampleHUD()
            VStack {
                HStack {
                    Spacer()
                    AxisDebugOverlay()
                }
                Spacer()
            }
        }
        .axisTouchOverlay(id: "hud", router: controller.router)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Axis Sample Playground")
                .font(.largeTitle).bold()
            Text("Live state from InputRouter – zero setup required.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var actionList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Actions")
                .font(.headline)
            ForEach(AxisSampleAction.allCases, id: \.self) { action in
                let state = controller.snapshot.actionState(for: action) ?? ActionState()
                HStack {
                    Text(action.identifier.capitalized)
                    Spacer()
                    StatusDot(isActive: state.isPressed)
                    Text(state.isPressed ? "Pressed" : "Idle")
                        .font(.callout)
                        .foregroundStyle(state.isPressed ? .green : .secondary)
                }
                .padding(10)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(state.justPressed ? Color.green.opacity(0.6) : Color.white.opacity(0.05), lineWidth: 1)
                )
            }
        }
    }

    private var axisList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Axes")
                .font(.headline)
            ForEach(AxisSampleAxis.allCases, id: \.self) { axis in
                let value = controller.snapshot.axisState(for: axis)?.value ?? 0
                VStack(alignment: .leading) {
                    HStack {
                        Text(axis.identifier)
                        Spacer()
                        Text(String(format: "%.2f", value))
                            .font(.callout)
                            .monospacedDigit()
                    }
                    ProgressView(value: (value + 1) / 2)
                        .tint(.orange)
                }
                .padding(10)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

private struct StatusDot: View {
    let isActive: Bool
    var body: some View {
        Circle()
            .fill(isActive ? .green : .gray.opacity(0.4))
            .frame(width: 10, height: 10)
    }
}

private struct SampleBackground: View {
    var body: some View {
        LinearGradient(colors: [.black, Color(red: 0.05, green: 0.05, blue: 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
    }
}

struct AxisSampleHUD: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                AxisTouchPad(axisX: "lookX", axisY: "lookY") {
                    padDecoration(title: "Look", size: min(geo.size.width, geo.size.height) * 0.3)
                }
                AxisTouchButton(identifier: "jump") {
                    buttonDecoration(title: "Jump")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(24)
                AxisTouchButton(identifier: "dash") {
                    buttonDecoration(title: "Dash")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .padding(24)
            }
        }
    }

    private func padDecoration(title: String, size: CGFloat) -> some View {
        Circle()
            .fill(.white.opacity(0.06))
            .frame(width: size, height: size)
            .overlay(Text(title).font(.caption).foregroundStyle(.white))
    }

    private func buttonDecoration(title: String) -> some View {
        Text(title.uppercased())
            .font(.headline)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.white.opacity(0.08), in: Capsule())
    }
}

#if DEBUG
struct AxisSampleView_Previews: PreviewProvider {
    static var previews: some View {
        AxisSampleView(controller: AxisSampleController())
            .preferredColorScheme(.dark)
    }
}
#endif
#endif
