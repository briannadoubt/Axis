import Foundation
#if canImport(os)
import os
#endif

public enum AxisAdapterLogLevel: Int, Comparable, Sendable {
    case debug = 0
    case info = 1
    case warning = 2
    case error = 3

    public static func < (lhs: AxisAdapterLogLevel, rhs: AxisAdapterLogLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public enum AxisAdapterLogger {
    private static let isEnabled = true
    private static let minimumLevel: AxisAdapterLogLevel = .info

    public static func log(_ level: AxisAdapterLogLevel, _ message: @autoclosure @escaping () -> String) {
        guard isEnabled, level >= minimumLevel else { return }
        #if canImport(os)
        if #available(iOS 14.0, macOS 11.0, tvOS 14.0, visionOS 1.0, *) {
            let logger = os.Logger(subsystem: "AxisAdapters", category: "Input")
            switch level {
            case .debug:
                logger.debug("\(message())")
            case .info:
                logger.info("\(message())")
            case .warning:
                logger.warning("\(message())")
            case .error:
                logger.error("\(message())")
            }
            return
        }
        #endif
        print("[AxisAdapters][\(level)] \(message())")
    }
}
