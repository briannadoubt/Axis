import AxisCore

public enum AxisPresetAction: String, CaseIterable, GameActionProtocol {
    case moveForward
    case moveBackward
    case moveLeft
    case moveRight
    case jump
    case dash
    case interact
    case primaryFire
    case secondaryFire
}

public enum AxisPresetAxis: String, CaseIterable, AxisIDProtocol {
    case moveX
    case moveY
    case lookX
    case lookY
}
