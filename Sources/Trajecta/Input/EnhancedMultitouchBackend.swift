import Foundation
import TrajectaCore

@MainActor final class EnhancedMultitouchBackend: TrackpadInputBackend {
    var onFrame: ((TouchFrame) -> Void)?
    var onStatus: ((String) -> Void)?
    var onCancel: (() -> Void)?
    var authorize: ((Set<UInt16>,Double) -> Bool)?
    private var reader: Process?
    private var task: Task<Void,Never>?
    private var session = HardwareSession()
    private(set) var devices: [TrackpadDevice] = []
    var capabilities: InputCapabilities {
        .init(globalContacts: !devices.isEmpty, localContacts: false, simulated: false, pressure: false,
              status: devices.isEmpty ? "Global input offline" : "Experimental · built-in trackpad")
    }
    func start() throws {
        stop()
        let process = Process(), pipe = Pipe()
        process.executableURL = Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("ContactReader")
        process.arguments = ["--stream"]
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { [weak self] child in
            Task { @MainActor in
                guard let self, self.reader === child else { return }
                self.stop()
                self.onStatus?("Global input unavailable (reader \(child.terminationStatus)). Use the local preview.")
            }
        }
        try process.run()
        reader = process
        let input = pipe.fileHandleForReading
        task = Task.detached { [weak self] in
            do {
                for try await line in input.bytes.lines {
                    if Task.isCancelled { return }
                    await self?.receive(line, from: process)
                }
            } catch {
                await self?.failed(process)
            }
        }
    }
    private func failed(_ process: Process) {
        guard reader === process else { return }
        stop()
        onStatus?("Trackpad disconnected. Restart global input in Advanced.")
    }
    private func receive(_ line: String, from process: Process) {
        guard reader === process else { return }
        if line == "ready" {
            devices = [.init(id: "internal", name: "Built-in trackpad", connected: true)]
            onStatus?("Experimental · built-in trackpad connected")
            return
        }
        let f = line.split(separator: " ")
        guard f.count == 6, let phase = Int(f[0]), let id = Int(f[1]),
              let x = Double(f[2]), let y = Double(f[3]), let mask = Int(f[4]), let time = Double(f[5]) else {
            failed(process)
            return
        }
        let codes: [UInt16] = [54,55,56,60,58,61,59,62,63]
        let keys = Set(codes.enumerated().compactMap { mask & (1 << $0.offset) != 0 ? $0.element : nil })
        let age = ProcessInfo.processInfo.systemUptime - time
        let allowed = !devices.isEmpty && age >= -0.01 && age < 0.12 && authorize?(keys,time) == true
        switch session.accept(phase: phase,id: id,point: Point(x,y),time: time,allowed: allowed) {
        case .cancel: onCancel?()
        case .frame(let frame): onFrame?(frame)
        case nil: break
        }
    }
    func interrupt() { session.interrupt() }
    func stop() {
        task?.cancel()
        task = nil
        let old = reader
        reader = nil
        if old?.isRunning == true { old?.terminate() }
        devices = []
        session = HardwareSession()
        onCancel?()
    }
}
