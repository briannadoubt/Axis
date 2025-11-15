#if canImport(SwiftUI)
import SwiftUI

@MainActor
final class AxisTelemetryViewModel: ObservableObject {
    @Published var events: [AxisTelemetryEvent] = []
    private var token: UUID?
    private let center: AxisTelemetryCenter

    init(center: AxisTelemetryCenter = .shared) {
        self.center = center
        Task {
            let snapshot = await center.recentEvents()
            await MainActor.run {
                self.events = snapshot
            }
            let subscription = await center.subscribe { [weak self] event in
                guard let self else { return }
                Task { @MainActor in
                    self.events.append(event)
                    if self.events.count > 200 {
                        self.events.removeFirst(self.events.count - 200)
                    }
                }
            }
            await MainActor.run {
                self.token = subscription
            }
        }
    }

    deinit {
        guard let token else { return }
        let center = self.center
        Task {
            await center.unsubscribe(token)
        }
    }
}

public struct AxisDebugOverlay: View {
    @StateObject private var model = AxisTelemetryViewModel()
    private let dateFormatter: DateFormatter

    public init() {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        self.dateFormatter = formatter
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Axis Telemetry")
                    .font(.headline)
                Spacer()
                Text("Events: \(model.events.count)")
                    .font(.caption)
            }
            ScrollView(.vertical) {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(model.events.suffix(50)) { event in
                        eventRow(event)
                    }
                }
            }
            .frame(maxHeight: 220)
        }
        .padding(12)
        .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(.white.opacity(0.1), lineWidth: 1)
        )
        .padding()
    }

    private func eventRow(_ event: AxisTelemetryEvent) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(event.kind.rawValue.uppercased())
                    .font(.caption2)
                    .foregroundStyle(kindColor(event.kind))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(kindColor(event.kind).opacity(0.15), in: Capsule())
                Spacer()
                Text(timestampString(for: event.timestamp))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text(event.message)
                .font(.callout)
            if !event.payload.isEmpty {
                Text(event.payload.map { "\($0.key)=\($0.value)" }.sorted().joined(separator: " | "))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(8)
        .background(.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 10))
    }

    private func timestampString(for uptime: TimeInterval) -> String {
        let date = Date(timeIntervalSinceNow: uptime - ProcessInfo.processInfo.systemUptime)
        return dateFormatter.string(from: date)
    }

    private func kindColor(_ kind: AxisTelemetryEventKind) -> Color {
        switch kind {
        case .input:
            return .blue
        case .action:
            return .green
        case .axis:
            return .orange
        case .haptic:
            return .purple
        case .note:
            return .gray
        }
    }
}
#endif
