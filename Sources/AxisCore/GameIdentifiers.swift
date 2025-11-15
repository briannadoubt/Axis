import Foundation

public protocol GameActionProtocol: Hashable, Sendable {
    var identifier: String { get }
}

public extension GameActionProtocol where Self: RawRepresentable, RawValue == String {
    var identifier: String { rawValue }
}

public protocol AxisIDProtocol: Hashable, Sendable {
    var identifier: String { get }
}

public extension AxisIDProtocol where Self: RawRepresentable, RawValue == String {
    var identifier: String { rawValue }
}
