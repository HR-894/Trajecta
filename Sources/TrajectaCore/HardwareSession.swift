import Foundation

/// Converts single-contact snapshots to edges. A veto lasts until all fingers lift.
public struct HardwareSession: Sendable {
    public enum Event: Sendable { case cancel, frame(TouchFrame) }
    private var finger: Contact?
    private var blocked = true
    private var previous = 0.0
    public init() {}
    public mutating func interrupt() {
        if finger != nil { blocked = true }
        finger = nil
    }
    public mutating func accept(phase: Int, id: Int, point: Point, time: Double, allowed: Bool) -> Event? {
        guard time.isFinite, time > previous, (0...7).contains(phase), point.isValid else {
            finger = nil
            blocked = true
            return .cancel
        }
        previous = time
        if phase == 3 || phase == 4 {
            if !allowed || (finger != nil && finger?.id != id) {
                let active = finger != nil
                blocked = true
                finger = nil
                return active ? .cancel : nil
            }
            guard !blocked else { return nil }
            let contact = Contact(id: id, point: point, phase: finger == nil ? .began : .moved)
            finger = contact
            return .frame(TouchFrame(timestamp: time, contacts: [contact]))
        }
        blocked = false
        guard var last = finger else { return nil }
        finger = nil
        guard allowed, phase >= 5, last.id == id else { return .cancel }
        last.phase = .ended
        return .frame(TouchFrame(timestamp: time, contacts: [last]))
    }
}
