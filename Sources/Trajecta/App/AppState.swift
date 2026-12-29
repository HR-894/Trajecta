import AppKit
import SwiftUI
@preconcurrency import ApplicationServices
import UniformTypeIdentifiers
import TrajectaCore

@MainActor @Observable final class AppState {
    var settings = AppSettings()
    var selectedLayoutID: UUID?
    var section = "Overview"
    var message = "Ready to explore. Simulator actions are previews by default."
    var hardwareStatus = "Starting built-in trackpad…"
    var hardwareReady = false
    var globalEnabled = UserDefaults.standard.object(forKey: "globalEnabled") as? Bool ?? true
    var hardwareTest = false
    var liveInteractions = 0
    var liveReleases = 0
    private var liveSession = false
    private var sessionBundle = ""
    private var earliestFrame = 0.0
    var held = false
    var simulateHold = false
    var publicCapture = false
    var executeActions = false
    var engine = ControlPadEngine()
    var frontmostBundle = ""
    var accessibility = AXIsProcessTrusted()
    var inputMonitoring = CGPreflightListenEventAccess()
    var retrainingID: UUID?
    var training = false
    var trainingSamples: [[Point]] = []
    var trainingName = "My gesture"
    var trainingAction = ActionCatalog.action("copy")
    var trainingPath: [Point] = []
    var lastPath: [Point] = []
    var sliderValues: [SliderSide:Double] = [:]
    private var sentValues: [SliderSide:Double] = [:]
    var storageBlocked = false
    let enhanced = EnhancedMultitouchBackend()
    let publicBackend = PublicInputBackend()
    let simulator = SimulatorInputBackend()
    let monitor = ModifierStateMonitor()
    let dispatcher = ActionDispatcher()
    let overlay = OverlayCoordinator()
    private var observers: [NSObjectProtocol] = []
    private var lastVisualUpdate = 0.0
    private var lastSliderAction = 0.0
    private let settingsURL: URL
    var editingIndex: Int { settings.layouts.firstIndex { $0.id == selectedLayoutID } ?? 0 }
    var layout: TrajectaCore.Layout {
        get { settings.layouts[editingIndex] }
        set { settings.layouts[editingIndex] = newValue }
    }
    var activeLayout: TrajectaCore.Layout { settings.resolvedLayout(bundleID: frontmostBundle) }
    var activationTitle: String { settings.activation.sorted { $0.rawValue < $1.rawValue }.map(\.title).joined(separator: " + ") }
    init() {
        settingsURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Trajecta/settings.json")
        if FileManager.default.fileExists(atPath: settingsURL.path) {
            do { settings = try Persistence.load(from: settingsURL) }
            catch { storageBlocked = true; message = "Settings could not be loaded. Original file preserved; saving is disabled. \(error.localizedDescription)" }
        }
        if CommandLine.arguments.contains("--hardware-check") {
            hardwareTest = true
            Task { @MainActor [weak self] in
                for _ in 0..<12 {
                    try? await Task.sleep(for: .seconds(5))
                    guard let self else { return }
                    let line = "connected=\(self.hardwareReady) contacts=\(self.liveInteractions) releases=\(self.liveReleases) active=\(self.liveSession) background=\(!NSApp.isActive)\n"
                    FileHandle.standardOutput.write(Data(line.utf8))
                }
            }
        }
        selectedLayoutID = settings.layouts[0].id
        frontmostBundle = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
        monitor.required = settings.activation
        monitor.onChange = { [weak self] value in self?.setHeld(value) }
        simulator.onFrame = { [weak self] frame in self?.process(frame) }
        publicBackend.onFrame = { [weak self] frame in self?.process(frame) }
        do { try simulator.start(); try publicBackend.start() } catch { message = error.localizedDescription }
        enhanced.onStatus = { [weak self] status in
            guard let self else { return }
            self.hardwareStatus = status
            self.hardwareReady = self.enhanced.capabilities.globalContacts
            if !self.hardwareReady { self.cancel() }
        }
        enhanced.onCancel = { [weak self] in
            guard let self, self.liveSession else { return }
            self.engine.reset()
            self.engine.setModifier(self.held)
            self.lastPath = []
            self.sliderValues = [:]
            self.sentValues = [:]
            self.message = "Interaction cancelled · lift all fingers"
            self.updateOverlay()
        }
        enhanced.authorize = { [weak self] keys, time in
            guard let self, self.settings.enabled, self.hardwareReady, !self.localMode else { return false }
            self.monitor.sample()
            guard self.liveSession, self.held, time >= self.earliestFrame,
                  ModifierKey.matches(self.settings.activation, pressed: keys) else { return false }
            guard NSWorkspace.shared.frontmostApplication?.bundleIdentifier == self.sessionBundle else {
                self.cancel()
                return false
            }
            return true
        }
        enhanced.onFrame = { [weak self] frame in
            guard let self, self.liveSession, self.held else { return }
            self.process(frame, hardware: true)
        }
        monitor.start()
        restartHardware()
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification, NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            let suspend = name == NSWorkspace.willSleepNotification || name == NSWorkspace.sessionDidResignActiveNotification
            let resume = name == NSWorkspace.didWakeNotification || name == NSWorkspace.sessionDidBecomeActiveNotification
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] notification in
                let bundle = (notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier
                Task { @MainActor in
                    guard let self else { return }
                    self.cancel()
                    if suspend { self.hardwareReady = false; self.enhanced.stop() }
                    if resume { self.restartHardware() }
                    if let bundle { self.frontmostBundle = bundle }
                    self.refreshPermissions()
                }
            })
        }
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.cancel() }
        })
    }
    var localMode: Bool { NSApp.isActive && (section == "Control Pad" || training) }
    func restartHardware() {
        cancel()
        hardwareReady = false
        enhanced.stop()
        UserDefaults.standard.set(globalEnabled, forKey: "globalEnabled")
        guard settings.enabled, globalEnabled else { hardwareStatus = "Global input paused"; return }
        hardwareStatus = "Connecting to built-in trackpad…"
        do { try enhanced.start() }
        catch { hardwareStatus = "Reader unavailable. Open the packaged Trajecta.app." }
    }
    func setHeld(_ value: Bool) {
        if !value && liveSession {
            liveReleases += 1
            enhanced.interrupt()
        }
        liveSession = value && settings.enabled && hardwareReady && !localMode
        if liveSession {
            sessionBundle = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
            frontmostBundle = sessionBundle
            message = "Control pad · " + activeLayout.name
        }
        held = value
        engine.setModifier(settings.enabled && (liveSession || (localMode && (value || simulateHold))))
        if engine.held { updateOverlay() } else { overlay.hide(); lastPath = []; sliderValues = [:]; sentValues = [:] }
    }
    func updateSimulationHold() { setHeld(held) }
    func cancel() {
        earliestFrame = ProcessInfo.processInfo.systemUptime
        enhanced.interrupt()
        simulateHold = false; held = false; monitor.reset(); engine.reset(); trainingPath = []; lastPath = []; sliderValues = [:]; sentValues = [:]; overlay.hide()
    }
    func save() {
        guard !storageBlocked else { return }
        do { try Persistence.save(settings, to: settingsURL) } catch { message = "Save failed: \(error.localizedDescription)" }
    }
    func settingsChanged() {
        monitor.required = settings.activation; restartHardware(); save()
    }
    private func flush(_ side: SliderSide, _ config: SliderConfiguration) throws {
        guard let value = sliderValues[side] else { return }
        let previous = sentValues[side] ?? (config.minimum + config.maximum) / 2
        guard value != previous else { return }
        try dispatcher.slider(config.actionID, value: value, previous: previous)
        sentValues[side] = value
    }
    func process(_ frame: TouchFrame, hardware: Bool = false) {
        guard settings.enabled, hardware == liveSession, hardware || localMode else { return }
        let layout = hardware ? activeLayout : self.layout
        let executeActions = hardware ? !hardwareTest : self.executeActions
        if hardware && frame.contacts.first?.phase == .began { liveInteractions += 1 }
        let previousState = engine.state
        var baseline: Double?
        var beganSliderSide: SliderSide?
        if engine.held, let first = frame.contacts.first, first.phase == .began,
           case .slider(let side) = ZoneDetector.zone(at: first.point,layout: layout) {
            beganSliderSide = side
            if executeActions, layout.slider(side).actionID == "volume" {
                do { baseline = try dispatcher.currentVolume() }
                catch {
                    message = error.localizedDescription
                    updateOverlay()
                    return
                }
            }
        }
        let outputs = engine.process(frame, layout: layout, sliderOrigin: baseline)
        if previousState == .waitingForTouch && engine.state == .touchingSlider {
            sliderValues = [:]
            sentValues = [:]
            if let beganSliderSide, let baseline { sentValues[beganSliderSide] = baseline }
        }
        for output in outputs {
            switch output {
            case .action(let action):
                message = "\(executeActions ? "Action" : "Preview"): \(action.name)"
                if hardware && [.shortcut,.openApplication,.openFile,.openURL,.text].contains(action.kind) && !engine.lastActionAllowedGlobally {
                    message = "Enable \"Allow globally\" on this button to run it in global mode."
                } else if executeActions {
                    do { try dispatcher.execute(action) } catch { message = error.localizedDescription }
                }
            case .slider(let side, let value):
                let config = layout.slider(side)
                sliderValues[side] = value
                message = "\(side.rawValue.capitalized) · \(config.actionID) · \(Int(value*100))%"
                if !ActionCatalog.sliderAvailable(config.actionID) { message = "\(config.actionID) is unavailable on this backend." }
                else if executeActions && frame.timestamp-lastSliderAction >= 0.06 {
                    do { try flush(side, config); lastSliderAction = frame.timestamp }
                    catch { message = error.localizedDescription }
                }
                if config.haptics { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
            case .unknownGesture: message = "Unknown or ambiguous gesture — no action executed."
            }
        }
        if executeActions, previousState == .touchingSlider, engine.state == .waitingForTouch,
           frame.contacts.count == 1, frame.contacts[0].phase == .ended {
            for side in Array(sliderValues.keys) {
                let config = layout.slider(side)
                guard ActionCatalog.sliderAvailable(config.actionID) else { continue }
                do { try flush(side, config) }
                catch { message = error.localizedDescription }
            }
            sentValues = [:]
        }
        if (frame.timestamp-lastVisualUpdate >= 1.0/60 && !engine.path.isEmpty) || !outputs.isEmpty || previousState != engine.state {
            lastVisualUpdate = frame.timestamp; lastPath = engine.path; updateOverlay()
        }
    }
    func captureTraining(_ point: Point, ended: Bool) {
        guard training, point.isValid else { return }
        if trainingPath.count < 2048 { trainingPath.append(point) }
        if ended {
            defer { trainingPath = [] }
            guard let sample = ShapeRecognitionEngine.normalize(trainingPath) else { message = "Draw a longer, single stroke."; return }
            if let first = trainingSamples.first, ShapeRecognitionEngine.similarity(first,sample) < 0.75 { message = "That sample differs too much. Try the same shape again."; return }
            if layout.gestures.filter({ $0.id != retrainingID }).contains(where: { $0.samples.contains { ShapeRecognitionEngine.similarity($0,sample) > 0.90 } }) { message = "Too similar to an existing gesture. Choose a more distinctive shape."; return }
            trainingSamples.append(sample)
            message = "Captured sample \(trainingSamples.count) of 3."
            if trainingSamples.count == 3 {
                if let retrainingID { layout.gestures.removeAll { $0.id == retrainingID } }
                retrainingID = nil
                layout.gestures.append(GestureTemplate(name: trainingName.isEmpty ? "Untitled gesture" : trainingName, samples: trainingSamples, action: trainingAction))
                training = false; trainingSamples = []; save(); message = "Gesture saved locally. Test it in the simulator."
            }
        }
    }
    func beginTraining() { cancel(); training = true; trainingSamples = []; trainingPath = [] }
    func stopTraining() { retrainingID = nil; training = false; trainingSamples = []; trainingPath = [] }
    func refreshPermissions() { accessibility = AXIsProcessTrusted(); inputMonitoring = CGPreflightListenEventAccess() }
    func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        accessibility = AXIsProcessTrustedWithOptions(options)
    }
    func requestInputMonitoring() { inputMonitoring = CGRequestListenEventAccess() }
    func updateOverlay() {
        guard engine.held, settings.overlay != "Hidden" else { overlay.hide(); return }
        overlay.show(live: liveSession, layout: liveSession ? activeLayout : layout, path: lastPath, message: message, full: settings.overlay == "Full Control Pad", nearPointer: settings.overlayPosition == "Pointer")
    }
    func addTemplate(_ template: TrajectaCore.Layout) {
        cancel(); var copy = template; copy.id = UUID(); copy.name += " Copy"
        settings.layouts.append(copy); selectedLayoutID = copy.id; save(); section = "App Layouts"
    }
    func importLayout() {
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.json]; panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            var imported = try Persistence.decodeLayout(Data(contentsOf: url))
            imported.id = UUID()
            for i in imported.buttons.indices { imported.buttons[i].allowGlobal = false }
            settings.layouts.append(imported); selectedLayoutID = imported.id; save()
            message = "Imported layout. \"Allow globally\" is off for all buttons."
        }
        catch { message = error.localizedDescription }
    }
    func exportLayout() {
        let panel = NSSavePanel(); panel.allowedContentTypes = [.json]; panel.nameFieldStringValue = "Trajecta-layout.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try Persistence.encodeLayout(layout).write(to: url, options: .atomic); message = "Layout exported." }
        catch { message = error.localizedDescription }
    }
    func exportDiagnostics() {
        refreshPermissions()
        let panel = NSSavePanel(); panel.nameFieldStringValue = "Trajecta-diagnostics.txt"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let text = "Trajecta 0.1 development\nOS: \(ProcessInfo.processInfo.operatingSystemVersionString)\nBackend: \(hardwareStatus)\nEnhanced: \(enhanced.capabilities.status)\nAccessibility: \(accessibility)\nInput Monitoring: \(inputMonitoring)\nNo touch paths, text, file paths, or application identifiers included.\n"
        do { try text.write(to: url, atomically: true, encoding: .utf8) } catch { message = error.localizedDescription }
    }
    func shutdown() {
        cancel(); monitor.stop(); publicBackend.stop(); simulator.stop(); enhanced.stop()
        for token in observers { NSWorkspace.shared.notificationCenter.removeObserver(token); NotificationCenter.default.removeObserver(token) }
        observers = []; save()
    }
}
