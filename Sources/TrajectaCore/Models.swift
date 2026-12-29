import Foundation

public struct Point: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
    public func distance(to other: Point) -> Double { hypot(x - other.x, y - other.y) }
    public var isValid: Bool { x.isFinite && y.isFinite && (0...1).contains(x) && (0...1).contains(y) }
}
public enum ContactPhase: String, Codable, Sendable { case began, moved, stationary, ended, cancelled }
public struct Contact: Sendable {
    public var id: Int
    public var point: Point
    public var phase: ContactPhase
    public var pressure: Double?
    public init(id: Int, point: Point, phase: ContactPhase, pressure: Double? = nil) {
        self.id = id; self.point = point; self.phase = phase; self.pressure = pressure
    }
}
/// Each frame is a complete snapshot, including any ended contacts for that frame.
public struct TouchFrame: Sendable {
    public var timestamp: Double
    public var contacts: [Contact]
    public init(timestamp: Double, contacts: [Contact]) { self.timestamp = timestamp; self.contacts = contacts }
}
public enum ModifierKey: String, Codable, CaseIterable, Identifiable, Sendable {
    case leftCommand, rightCommand, eitherCommand, leftOption, rightOption, eitherOption
    case leftControl, rightControl, eitherControl, leftShift, rightShift, eitherShift, fn
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .leftCommand: "Left Command"; case .rightCommand: "Right Command"; case .eitherCommand: "Either Command"
        case .leftOption: "Left Option"; case .rightOption: "Right Option"; case .eitherOption: "Either Option"
        case .leftControl: "Left Control"; case .rightControl: "Right Control"; case .eitherControl: "Either Control"
        case .leftShift: "Left Shift"; case .rightShift: "Right Shift"; case .eitherShift: "Either Shift"; case .fn: "Fn"
        }
    }
    public var keyCodes: Set<UInt16> {
        switch self {
        case .leftCommand: [55]; case .rightCommand: [54]; case .eitherCommand: [54,55]
        case .leftOption: [58]; case .rightOption: [61]; case .eitherOption: [58,61]
        case .leftControl: [59]; case .rightControl: [62]; case .eitherControl: [59,62]
        case .leftShift: [56]; case .rightShift: [60]; case .eitherShift: [56,60]; case .fn: [63]
        }
    }
    public static func matches(_ required: Set<ModifierKey>, pressed: Set<UInt16>) -> Bool {
        !required.isEmpty && required.allSatisfy { !$0.keyCodes.isDisjoint(with: pressed) }
    }
}
public enum ActionKind: String, Codable, CaseIterable, Sendable {
    case keyboard, media, openURL, openFile, openApplication, text, shortcut, unavailable
}
public struct Action: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var icon: String
    public var kind: ActionKind
    public var keyCode: UInt16?
    public var modifiers: [String]
    public var argument: String
    public init(id: String, name: String, icon: String = "command", kind: ActionKind = .keyboard, keyCode: UInt16? = nil, modifiers: [String] = [], argument: String = "") {
        self.id = id; self.name = name; self.icon = icon; self.kind = kind; self.keyCode = keyCode; self.modifiers = modifiers; self.argument = argument
    }
}
public struct PadButton: Codable, Equatable, Identifiable, Sendable {
    public var id = UUID()
    public var label: String
    public var icon: String
    public var width: Double = 1
    public var action: Action
    public var allowGlobal = false
    public init(_ action: Action, allowGlobal: Bool = false) {
        self.action = action; label = action.name; icon = action.icon; self.allowGlobal = allowGlobal
    }
    enum CodingKeys: String, CodingKey { case id, label, icon, width, action, allowGlobal }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        action = try c.decode(Action.self, forKey: .action)
        label = try c.decodeIfPresent(String.self, forKey: .label) ?? action.name
        icon = try c.decodeIfPresent(String.self, forKey: .icon) ?? action.icon
        width = try c.decodeIfPresent(Double.self, forKey: .width) ?? 1
        allowGlobal = try c.decodeIfPresent(Bool.self, forKey: .allowGlobal) ?? false
    }
}
public enum SliderSide: String, Codable, CaseIterable, Identifiable, Sendable {
    case left, right, bottom
    public var id: String { rawValue }
}
public struct SliderConfiguration: Codable, Equatable, Sendable {
    public var enabled = true
    public var width = 0.14
    public var sensitivity = 1.0
    public var minimum = 0.0
    public var maximum = 1.0
    public var step = 0.05
    public var inverted = false
    public var haptics = false
    public var visualFeedback = true
    public var actionID = "volume"
    public init(enabled: Bool = true, actionID: String = "volume") { self.enabled = enabled; self.actionID = actionID }
    public func value(origin: Double, delta: Double) -> Double {
        let raw = origin + delta * sensitivity * (maximum - minimum) * (inverted ? -1 : 1)
        let stepped = step > 0 ? minimum + ((raw - minimum) / step).rounded() * step : raw
        return min(maximum, max(minimum, stepped))
    }
}
public struct GestureTemplate: Codable, Equatable, Identifiable, Sendable {
    public var id = UUID()
    public var name: String
    public var icon = "scribble.variable"
    public var samples: [[Point]]
    public var action: Action
    public init(name: String, samples: [[Point]], action: Action) { self.name = name; self.samples = samples; self.action = action }
}
public struct Layout: Codable, Equatable, Identifiable, Sendable {
    public var id = UUID()
    public var name: String
    public var bundleIDs: [String] = []
    public var enabled = true
    public var left = SliderConfiguration()
    public var right = SliderConfiguration(actionID: "scroll")
    public var bottom = SliderConfiguration(enabled: false, actionID: "zoom")
    public var buttons: [PadButton]
    public var gestures: [GestureTemplate] = []
    public var confidence = 0.82
    public var margin = 0.08
    public init(name: String = "Global", buttons: [PadButton] = ActionCatalog.media.map { PadButton($0) }) { self.name = name; self.buttons = buttons }
    public func slider(_ side: SliderSide) -> SliderConfiguration {
        switch side { case .left: left; case .right: right; case .bottom: bottom }
    }
    public mutating func setSlider(_ side: SliderSide, _ config: SliderConfiguration) {
        switch side { case .left: left = config; case .right: right = config; case .bottom: bottom = config }
    }
    public func validate() throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              (1...8).contains(buttons.count), Set(buttons.map(\.id)).count == buttons.count,
              buttons.allSatisfy({ $0.width.isFinite && $0.width > 0 && $0.width <= 10 }),
              confidence.isFinite, margin.isFinite, (0.5...1).contains(confidence), (0...1).contains(margin) else { throw ModelError.invalidLayout }
        for side in SliderSide.allCases {
            let s = slider(side)
            guard [s.width,s.sensitivity,s.minimum,s.maximum,s.step].allSatisfy(\.isFinite),
                  (0.05...0.3).contains(s.width), (0.1...5).contains(s.sensitivity),
                  s.minimum >= 0, s.maximum <= 1, s.minimum < s.maximum, s.step >= 0, s.step <= 1 else { throw ModelError.invalidLayout }
        }
        guard gestures.count <= 100, Set(gestures.map(\.id)).count == gestures.count else { throw ModelError.invalidLayout }
        for g in gestures {
            guard g.samples.count == 3, g.samples.allSatisfy({ $0.count == 64 && $0.allSatisfy(\.isValid) }) else { throw ModelError.invalidLayout }
        }
    }
}
public enum ModelError: Error, LocalizedError {
    case invalidLayout, unsupportedSchema, oversizedFile
    public var errorDescription: String? {
        switch self { case .invalidLayout: "The layout contains invalid settings or gesture samples."; case .unsupportedSchema: "This file uses an unsupported schema version."; case .oversizedFile: "Layout files must be smaller than 5 MB." }
    }
}
public struct AppSettings: Codable, Sendable {
    public var schemaVersion = 1
    public var enabled = true
    public var activation: Set<ModifierKey> = [.rightCommand]
    public var layouts: [Layout] = [Layout()]
    public var overlay = "Full Control Pad"
    public var overlayPosition = "Bottom"
    public var onboardingComplete = false
    public init() {}
    public func resolvedLayout(bundleID: String?) -> Layout {
        layouts.dropFirst().first { $0.enabled && $0.bundleIDs.contains(bundleID ?? "") } ?? layouts[0]
    }
    public func validate() throws {
        guard schemaVersion == 1 else { throw ModelError.unsupportedSchema }
        guard !layouts.isEmpty, layouts.count <= 200, Set(layouts.map(\.id)).count == layouts.count, !activation.isEmpty else { throw ModelError.invalidLayout }
        try layouts.forEach { try $0.validate() }
    }
}
