import AppKit
import CoreGraphics
import TrajectaCore

@MainActor final class ModifierStateMonitor {
    var required: Set<ModifierKey> = [.rightCommand]
    var onChange: ((Bool) -> Void)?
    private var local: Any?
    private var global: Any?
    private var watchdog: Timer?
    private var held = false
    private var activatedAt = Date.distantPast
    private var expired = false
    func start() {
        stop()
        expired = false
        local = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            MainActor.assumeIsolated { self?.sample() }
            return event
        }
        global = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] _ in
            Task { @MainActor in self?.sample() }
        }
    }
    func sample() {
        let codes: [UInt16] = [54,55,56,60,58,61,59,62,63]
        let flags = CGEventSource.flagsState(.hidSystemState).rawValue
        let bits: [UInt64] = [16,8,2,4,32,64,1,8192,0x800000]
        let pressed = Set(zip(codes,bits).compactMap { flags & $1 == 0 ? nil : $0 })
        let matches = ModifierKey.matches(required, pressed: pressed)
        if !matches { expired = false }
        let next = matches && !expired
        guard next != held else { return }
        held = next
        watchdog?.invalidate(); watchdog = nil
        if next {
            activatedAt = Date()
            // Recovery only runs while active; hard lease prevents indefinite activation after missed releases.
            watchdog = Timer.scheduledTimer(withTimeInterval: 0.033, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self else { return }
                    if Date().timeIntervalSince(self.activatedAt) > 30 { self.expired = true }
                    self.sample()
                }
            }
        }
        onChange?(next)
    }
    func reset() { expired = held; held = false; watchdog?.invalidate(); watchdog = nil; onChange?(false) }
    func stop() {
        if let local { NSEvent.removeMonitor(local) }; if let global { NSEvent.removeMonitor(global) }
        local = nil; global = nil; reset()
    }
}
