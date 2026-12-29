import AppKit
import ApplicationServices
import CoreAudio
import TrajectaCore

struct ActionAvailability { let available: Bool; let reason: String }
@MainActor protocol ActionProtocol { func execute(_ action: Action) throws }
@MainActor enum ActionAvailabilityChecker {
    static func check(_ action: Action) -> ActionAvailability {
        if action.kind == .unavailable { return .init(available: false, reason: "No validated implementation for this Mac.") }
        if [.keyboard,.media,.text].contains(action.kind) && !AXIsProcessTrusted() { return .init(available: false, reason: "Accessibility permission is required to post input.") }
        return .init(available: true, reason: action.kind == .keyboard ? "Keyboard shortcut mapping; depends on the target app and keyboard layout." : "Available")
    }
}
@MainActor final class ActionRegistry { let actions = ActionCatalog.all }
@MainActor final class ActionDispatcher: ActionProtocol {
    enum Failure: LocalizedError {
        case message(String)
        var errorDescription: String? { if case .message(let message) = self { message } else { nil } }
    }
    func execute(_ action: Action) throws {
        let availability = ActionAvailabilityChecker.check(action)
        guard availability.available else { throw Failure.message(availability.reason) }
        switch action.kind {
        case .keyboard:
            guard let code = action.keyCode, code <= 127 else { throw Failure.message("Use a valid macOS virtual key code (0–127).") }
            try postKey(code, modifiers: action.modifiers)
        case .media:
            let codes = ["play":16, "next":17, "previous":18, "mute":7, "volumeUp":0, "volumeDown":1]
            guard let key = codes[action.argument] else { throw Failure.message("Unknown media action.") }
            for down in [true,false] {
                let data = (key << 16) | ((down ? 0xA : 0xB) << 8)
                guard let event = NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, subtype: 8, data1: data, data2: -1)?.cgEvent else { throw Failure.message("Could not create media event.") }
                event.post(tap: .cghidEventTap)
            }
        case .openURL:
            guard let url = URL(string: action.argument), ["https","http"].contains(url.scheme?.lowercased() ?? ""), url.host != nil else { throw Failure.message("Only valid HTTP and HTTPS URLs are allowed.") }
            guard NSWorkspace.shared.open(url) else { throw Failure.message("Could not open URL.") }
        case .openFile, .openApplication:
            let path = (action.argument as NSString).expandingTildeInPath
            guard path.hasPrefix("/"), FileManager.default.fileExists(atPath: path) else { throw Failure.message("Choose an existing absolute file path.") }
            let url = URL(fileURLWithPath: path).resolvingSymlinksInPath()
            if action.kind == .openApplication {
                guard url.pathExtension == "app" else { throw Failure.message("Select an application bundle.") }
            } else {
                let blocked = ["sh","command","py","js","scpt","applescript","workflow","app","pkg"]
                guard !blocked.contains(url.pathExtension.lowercased()), !FileManager.default.isExecutableFile(atPath: url.path) || url.hasDirectoryPath else { throw Failure.message("Executable content must not be opened as a document.") }
            }
            guard NSWorkspace.shared.open(url) else { throw Failure.message("Could not open the selected item.") }
        case .text:
            guard action.argument.utf16.count <= 10_000 else { throw Failure.message("Text is limited to 10,000 UTF-16 units.") }
            let chars = Array(action.argument.utf16)
            for down in [true,false] {
                guard let event = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: down) else { throw Failure.message("Could not create text event.") }
                event.flags = []
                event.keyboardSetUnicodeString(stringLength: chars.count, unicodeString: chars)
                event.post(tap: .cghidEventTap)
            }
        case .shortcut:
            guard !action.argument.isEmpty, action.argument.count <= 200 else { throw Failure.message("Enter the name of a trusted local Shortcut.") }
            var components = URLComponents(); components.scheme = "shortcuts"; components.host = "run-shortcut"
            components.queryItems = [URLQueryItem(name: "name", value: action.argument)]
            guard let url = components.url, NSWorkspace.shared.open(url) else { throw Failure.message("Shortcuts could not be opened.") }
        case .unavailable: throw Failure.message("This action is unavailable.")
        }
    }
    func postKey(_ key: UInt16, modifiers: [String]) throws {
        var flags: CGEventFlags = []
        for modifier in modifiers {
            switch modifier { case "command": flags.insert(.maskCommand); case "option": flags.insert(.maskAlternate); case "control": flags.insert(.maskControl); case "shift": flags.insert(.maskShift); default: break }
        }
        guard let down = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: true), let up = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: false) else { throw Failure.message("Could not create keyboard events.") }
        down.flags = flags; up.flags = flags
        down.post(tap: .cghidEventTap); up.post(tap: .cghidEventTap)
    }
    func slider(_ id: String, value: Double, previous: Double) throws {
        guard ActionCatalog.sliderAvailable(id) else { throw Failure.message("This slider action is not supported.") }
        if id == "volume" { try setVolume(Float(value)); return }
        guard AXIsProcessTrusted() else { throw Failure.message("Accessibility permission is required.") }
        let positive = value > previous
        switch id {
        case "scroll":
            guard let event = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: Int32((value-previous)*800), wheel2: 0, wheel3: 0) else { throw Failure.message("Could not create scroll event.") }
            event.flags = []; event.post(tap: .cghidEventTap)
        case "zoom": try postKey(positive ? 24 : 27, modifiers: ["command"])
        case "tabs": try postKey(48, modifiers: positive ? ["control"] : ["control","shift"])
        case "applications": try postKey(48, modifiers: positive ? ["command"] : ["command","shift"])
        case "desktops": try postKey(positive ? 124 : 123, modifiers: ["control"])
        case "undoRedo": try postKey(6, modifiers: positive ? ["command","shift"] : ["command"])
        default: break
        }
    }
    private func volumeOutput() throws -> (AudioDeviceID, AudioObjectPropertyAddress) {
        var device = AudioDeviceID(0); var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr else { throw Failure.message("No default audio output.") }
        address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
        var writable: DarwinBoolean = false
        guard AudioObjectHasProperty(device,&address), AudioObjectIsPropertySettable(device,&address,&writable) == noErr, writable.boolValue else { throw Failure.message("This audio output does not expose a writable master volume. Use Volume Up / Down buttons.") }
        return (device,address)
    }
    func currentVolume() throws -> Double {
        var (device,address) = try volumeOutput()
        var value: Float = 0
        var size = UInt32(MemoryLayout<Float>.size)
        guard AudioObjectGetPropertyData(device,&address,0,nil,&size,&value) == noErr,
              (0...1).contains(value) else { throw Failure.message("Cannot read the current output volume.") }
        return Double(value)
    }
    private func setVolume(_ value: Float) throws {
        var (device,address) = try volumeOutput()
        var volume = max(0,min(1,value))
        guard AudioObjectSetPropertyData(device,&address,0,nil,UInt32(MemoryLayout<Float>.size),&volume) == noErr else { throw Failure.message("Audio output rejected the volume change.") }
    }
}
