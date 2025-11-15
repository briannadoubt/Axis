#if canImport(SwiftUI)
import SwiftUI
import AxisSamples

@main
struct AxisSampleApp: App {
    @StateObject private var controller = AxisSampleController()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            AxisSampleView(controller: controller)
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .background else { return }
                    controller.shutdown()
                }
        }
    }
}
#else
@main
struct AxisSampleApp {
    static func main() {
        print("AxisSampleApp requires SwiftUI (iOS 17/macOS 14/tvOS 17/visionOS).")
    }
}
#endif
