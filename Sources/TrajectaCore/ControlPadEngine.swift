import Foundation
public enum Zone: Equatable, Sendable { case slider(SliderSide), button(Int), center }
public enum ZoneDetector {
    public static func zone(at p: Point, layout: Layout) -> Zone {
        if p.y >= 0.84 {
            let widths = layout.buttons.map { layout.buttons.count <= 3 ? $0.width : 1 }
            let total = widths.reduce(0,+); var x = 0.0
            for (i,w) in widths.enumerated() { x += w / total; if p.x <= x { return .button(i) } }
        }
        if layout.bottom.enabled && p.y <= layout.bottom.width { return .slider(.bottom) }
        if layout.left.enabled && p.x <= layout.left.width { return .slider(.left) }
        if layout.right.enabled && p.x >= 1-layout.right.width { return .slider(.right) }
        return .center
    }
}
public enum PadState: String, Sendable { case inactive, modifierHeld, waitingForTouch, touchingSlider, touchingButton, drawingGesture, executingAction, cancelling, returningToNormal }
public enum EngineOutput: Equatable, Sendable {
    case action(Action), slider(SliderSide, Double), unknownGesture
}
public struct ControlPadEngine: Sendable {
    public private(set) var state = PadState.inactive
    public private(set) var path: [Point] = []
    public private(set) var held = false
    public private(set) var lastActionAllowedGlobally = false
    private var contactID: Int?
    private var zone: Zone?
    private var start = Point(0,0)
    private var origin = 0.5
    private var lastValue: Double?
    private var lastTimestamp = -Double.infinity
    private var mustLift = false
    private var activeContacts: Set<Int> = []
    public init() {}
    public mutating func setModifier(_ down: Bool) {
        guard down != held else { return }
        held = down
        if down { state = .modifierHeld; mustLift = !activeContacts.isEmpty; state = .waitingForTouch }
        else { cancel(); state = .returningToNormal; state = .inactive }
    }
    public mutating func cancel() {
        state = .cancelling; contactID = nil; zone = nil; path.removeAll(keepingCapacity: true); lastValue = nil; lastActionAllowedGlobally = false; mustLift = true
        state = held ? .waitingForTouch : .inactive
    }
    public mutating func reset() { held = false; activeContacts = []; lastTimestamp = -.infinity; cancel(); state = .inactive }
    public mutating func process(_ frame: TouchFrame, layout: Layout, sliderOrigin: Double? = nil) -> [EngineOutput] {
        guard frame.timestamp.isFinite, frame.timestamp > lastTimestamp else { return [] }
        lastTimestamp = frame.timestamp
        lastActionAllowedGlobally = false
        let live = frame.contacts.filter { $0.phase != .ended && $0.phase != .cancelled }
        activeContacts = Set(live.map(\.id))
        guard frame.contacts.allSatisfy({ $0.point.isValid }), Set(frame.contacts.map(\.id)).count == frame.contacts.count else { cancel(); return [] }
        guard held else { return [] }
        if frame.contacts.count > 1 || frame.contacts.contains(where: { $0.phase == .cancelled }) { cancel(); return [] }
        if mustLift { if live.isEmpty { mustLift = false }; return [] }
        if let id = contactID {
            guard let contact = frame.contacts.first(where: { $0.id == id }) else { cancel(); if live.isEmpty { mustLift = false }; return [] }
            if contact.phase == .ended {
                var outputs: [EngineOutput] = []
                switch zone {
                case .button(let i):
                    if layout.buttons.indices.contains(i), ZoneDetector.zone(at: contact.point, layout: layout) == .button(i) {
                        lastActionAllowedGlobally = layout.buttons[i].allowGlobal
                        outputs = [.action(layout.buttons[i].action)]
                    }
                case .center:
                    path.append(contact.point)
                    if let match = ShapeRecognitionEngine.recognize(path, templates: layout.gestures, threshold: layout.confidence, margin: layout.margin) { outputs = [.action(match.template.action)] }
                    else if ShapeRecognitionEngine.normalize(path) != nil { outputs = [.unknownGesture] }
                default: break
                }
                state = .executingAction; contactID = nil; zone = nil; path.removeAll(keepingCapacity: true); lastValue = nil; state = .waitingForTouch
                return outputs
            }
            if case .slider(let side) = zone {
                let config = layout.slider(side)
                let delta = side == .bottom ? contact.point.x-start.x : contact.point.y-start.y
                if lastValue == origin && abs(delta) < 0.015 { return [] }
                let value = config.value(origin: origin, delta: delta)
                if value != lastValue { lastValue = value; return [.slider(side,value)] }
            } else if zone == .center && path.count < 2048 { path.append(contact.point) }
            return []
        }
        guard let contact = live.first, contact.phase == .began else { return [] }
        contactID = contact.id; start = contact.point; zone = ZoneDetector.zone(at: start, layout: layout)
        switch zone {
        case .slider(let side):
            let config = layout.slider(side)
            origin = sliderOrigin ?? (config.minimum + config.maximum)/2
            lastValue = origin
            state = .touchingSlider
        case .button: state = .touchingButton
        case .center: state = .drawingGesture; path = [start]
        case nil: break
        }
        return []
    }
}
