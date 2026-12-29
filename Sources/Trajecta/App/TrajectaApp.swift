import SwiftUI
import AppKit
@main struct TrajectaApp: App {
    @State private var state = AppState()
    var body: some Scene {
        Window("Trajecta", id: "main") {
            MainView(state: state)
                .frame(minWidth: 950, minHeight: 670)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in state.shutdown() }
        }.defaultSize(width: 1120, height: 790)
        MenuBarExtra("Trajecta", systemImage: "point.topleft.down.to.point.bottomright.curvepath") {
            MenuContents(state: state)
        }
    }
}
struct MenuContents: View {
    @Bindable var state: AppState
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Toggle("Trajecta enabled", isOn: $state.settings.enabled).onChange(of: state.settings.enabled) { state.settingsChanged() }
        Text("Active: \(state.activeLayout.name)")
        Text(state.hardwareStatus)
        Divider()
        Button("Open Settings") { show("Overview") }.keyboardShortcut(",")
        Button("Open Gesture Trainer") { show("Drawn Gestures") }
        Button("Open Preview") { show("Control Pad") }
        Button("Check Permissions") { state.refreshPermissions(); show("Permissions") }
        Divider()
        Button("Quit Trajecta") { state.shutdown(); NSApplication.shared.terminate(nil) }.keyboardShortcut("q")
    }
    private func show(_ section: String) { state.section = section; openWindow(id: "main"); NSApp.activate(ignoringOtherApps: true) }
}
