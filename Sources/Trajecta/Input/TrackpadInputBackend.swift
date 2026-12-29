import AppKit
import TrajectaCore

struct InputCapabilities: Sendable {
    let globalContacts: Bool
    let localContacts: Bool
    let simulated: Bool
    let pressure: Bool
    let status: String
}
struct TrackpadDevice: Identifiable, Sendable { let id: String; let name: String; let connected: Bool }
@MainActor protocol TrackpadInputBackend: AnyObject {
    var capabilities: InputCapabilities { get }
    var devices: [TrackpadDevice] { get }
    var onFrame: ((TouchFrame) -> Void)? { get set }
    func start() throws
    func stop()
}
@MainActor final class PublicInputBackend: TrackpadInputBackend {
    let capabilities = InputCapabilities(globalContacts: false, localContacts: true, simulated: false, pressure: false, status: "Public AppKit · contacts only inside the capture view")
    private(set) var devices: [TrackpadDevice] = []
    var onFrame: ((TouchFrame) -> Void)?
    private var listening = false
    func start() throws { listening = true }
    func stop() { listening = false; devices = [] }
    func receive(_ frame: TouchFrame) {
        guard listening else { return }
        if devices.isEmpty { devices = [TrackpadDevice(id: "appkit-local", name: "AppKit touch source (model unavailable)", connected: true)] }
        onFrame?(frame)
    }
}
@MainActor final class SimulatorInputBackend: TrackpadInputBackend {
    let capabilities = InputCapabilities(globalContacts: false, localContacts: false, simulated: true, pressure: false, status: "Simulator · mouse input, not hardware contacts")
    let devices = [TrackpadDevice(id: "simulator", name: "Simulated trackpad", connected: true)]
    var onFrame: ((TouchFrame) -> Void)?
    private var listening = false
    func start() throws { listening = true }
    func stop() { listening = false }
    func receive(_ frame: TouchFrame) { if listening { onFrame?(frame) } }
}
