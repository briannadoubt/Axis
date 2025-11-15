import Foundation

public enum InputDevice: Hashable, Sendable {
    case keyboard
    case mouse
    case gameController(String?)
    case tvRemote
    case virtualController(String?)
    case touchOverlay(String?)
    case spatial
    case custom(String)

    public var identifier: String {
        switch self {
        case .keyboard:
            return "keyboard"
        case .mouse:
            return "mouse"
        case let .gameController(id):
            return "controller_\(InputDevice.normalize(id ?? "default"))"
        case .tvRemote:
            return "tvremote"
        case let .virtualController(name):
            return "virtual_controller_\(InputDevice.normalize(name ?? "default"))"
        case let .touchOverlay(name):
            return "touch_\(InputDevice.normalize(name ?? "default"))"
        case .spatial:
            return "spatial"
        case let .custom(value):
            return value
        }
    }

    private static func normalize(_ value: String) -> String {
        value.replacingOccurrences(of: " ", with: "_")
    }
}

public enum KeyboardKey: UInt16, CaseIterable, Sendable {
    case a = 4
    case b = 5
    case c = 6
    case d = 7
    case e = 8
    case f = 9
    case g = 10
    case h = 11
    case i = 12
    case j = 13
    case k = 14
    case l = 15
    case m = 16
    case n = 17
    case o = 18
    case p = 19
    case q = 20
    case r = 21
    case s = 22
    case t = 23
    case u = 24
    case v = 25
    case w = 26
    case x = 27
    case y = 28
    case z = 29
    case digit1 = 30
    case digit2 = 31
    case digit3 = 32
    case digit4 = 33
    case digit5 = 34
    case digit6 = 35
    case digit7 = 36
    case digit8 = 37
    case digit9 = 38
    case digit0 = 39
    case returnOrEnter = 40
    case escape = 41
    case deleteOrBackspace = 42
    case tab = 43
    case space = 44
    case minus = 45
    case equal = 46
    case leftBracket = 47
    case rightBracket = 48
    case backslash = 49
    case semicolon = 51
    case apostrophe = 52
    case graveAccent = 53
    case comma = 54
    case period = 55
    case slash = 56
    case capsLock = 57
    case f1 = 58
    case f2 = 59
    case f3 = 60
    case f4 = 61
    case f5 = 62
    case f6 = 63
    case f7 = 64
    case f8 = 65
    case f9 = 66
    case f10 = 67
    case f11 = 68
    case f12 = 69
    case printScreen = 70
    case scrollLock = 71
    case pause = 72
    case insert = 73
    case home = 74
    case pageUp = 75
    case deleteForward = 76
    case end = 77
    case pageDown = 78
    case rightArrow = 79
    case leftArrow = 80
    case downArrow = 81
    case upArrow = 82
    case numLock = 83
    case leftControl = 224
    case leftShift = 225
    case leftAlt = 226
    case leftGUI = 227
    case rightControl = 228
    case rightShift = 229
    case rightAlt = 230
    case rightGUI = 231

    public var identifier: String {
        "key_\(rawValue)"
    }

    public static func from(code: UInt16) -> KeyboardKey? {
        KeyboardKey(rawValue: code)
    }
}

public enum MouseButton: String, CaseIterable, Sendable {
    case left = "mouse_left"
    case right = "mouse_right"
    case middle = "mouse_middle"
    case button4 = "mouse_button_4"
    case button5 = "mouse_button_5"

    public var identifier: String { rawValue }
}

public enum MouseAxis: String, CaseIterable, Sendable {
    case pointerDeltaX = "pointer_delta_x"
    case pointerDeltaY = "pointer_delta_y"
    case scrollX = "scroll_x"
    case scrollY = "scroll_y"

    public var identifier: String { rawValue }
}

public enum ControllerButton: String, CaseIterable, Sendable {
    case south = "button_a"
    case east = "button_b"
    case west = "button_x"
    case north = "button_y"
    case leftShoulder = "button_l1"
    case rightShoulder = "button_r1"
    case leftTrigger = "button_l2"
    case rightTrigger = "button_r2"
    case leftThumbstick = "button_l3"
    case rightThumbstick = "button_r3"
    case menu = "button_menu"
    case options = "button_options"
    case share = "button_share"
    case home = "button_home"
    case pause = "pause"

    public var identifier: String { rawValue }
}

public enum ControllerAxis: String, CaseIterable, Sendable {
    case leftStickX = "left_stick_x"
    case leftStickY = "left_stick_y"
    case rightStickX = "right_stick_x"
    case rightStickY = "right_stick_y"
    case dpadX = "dpad_x"
    case dpadY = "dpad_y"
    case leftTrigger = "left_trigger"
    case rightTrigger = "right_trigger"

    public var identifier: String { rawValue }
}

public enum TVRemoteButton: String, CaseIterable, Sendable {
    case select = "remote_select"
    case menu = "remote_menu"
    case home = "remote_home"
    case playPause = "remote_play_pause"

    public var identifier: String { rawValue }
}

public enum TVRemoteAxis: String, CaseIterable, Sendable {
    case dpadX = "remote_dpad_x"
    case dpadY = "remote_dpad_y"

    public var identifier: String { rawValue }
}

public enum SpatialInput: String, CaseIterable, Sendable {
    case handDeltaX = "hand_dx"
    case handDeltaY = "hand_dy"
    case handDeltaZ = "hand_dz"
    case pinch = "pinch"

    public var identifier: String { rawValue }
}
