import SwiftUI
import AppKit
import TrajectaCore

struct MainView: View {
    @Bindable var state: AppState
    @State private var updateChecker = UpdateChecker()
    private let sections = ["Overview","Control Pad","Sliders","Buttons","Drawn Gestures","App Layouts","Templates","Appearance","Permissions","Advanced","About"]
    private let icons = ["square.grid.2x2","rectangle.and.hand.point.up.left","slider.horizontal.3","rectangle.split.3x1","scribble.variable","app.badge","square.stack.3d.up","paintpalette","lock.shield","gearshape.2","info.circle"]
    var body: some View {
        NavigationSplitView {
            VStack(alignment: .leading,spacing: 4) {
                HStack(spacing: 11) {
                    Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                        .font(.system(size: 17,weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 36,height: 36)
                        .background(
                            LinearGradient(colors: [.teal, Color(red: 0.1, green: 0.43, blue: 0.48)], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 11)
                        )
                        .shadow(color: .teal.opacity(0.28), radius: 8, y: 3)
                    Text("Trajecta").font(.title2.weight(.semibold))
                }
                .padding(.top,24)
                .padding(.horizontal,18)
                Text("Every gesture has a path.").font(.caption).foregroundStyle(.secondary).padding(.horizontal,18).padding(.bottom,20)
                List(selection: $state.section) {
                    ForEach(Array(sections.enumerated()),id: \.element) { index,name in Label(name,systemImage: icons[index]).tag(name).padding(.vertical,5) }
                }.listStyle(.sidebar)
                HStack(spacing: 8) {
                    Circle().fill(.orange).frame(width: 7,height: 7)
                    Text("Experimental input").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                }
                .padding(.horizontal,18)
                .padding(.vertical,14)
            }.navigationSplitViewColumnWidth(225)
        } detail: {
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading,spacing: 5) {
                        Text(state.section).font(.system(size: 28,weight: .semibold))
                        Text(subtitle).font(.callout).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Label(state.engine.held ? "Modifier held" : "Standby",systemImage: state.engine.held ? "waveform.path" : "circle.dotted")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(state.engine.held ? .teal : .secondary)
                        .padding(.horizontal,12)
                        .padding(.vertical,7)
                        .background(state.engine.held ? Color.teal.opacity(0.1) : Color.secondary.opacity(0.08),in: Capsule())
                }.padding(28)
                Divider()
                ScrollView {
                    VStack(alignment: .leading,spacing: 20) {
                        if !state.settings.onboardingComplete { onboarding }
                        content
                    }.padding(28).frame(maxWidth: 980,alignment: .leading).frame(maxWidth: .infinity)
                }.background {
                    ZStack {
                        Color(nsColor: .windowBackgroundColor)
                        LinearGradient(colors: [Color.teal.opacity(0.035), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                    }
                }
                Divider()
                HStack { Image(systemName: "info.circle").foregroundStyle(.teal); Text(state.message).font(.caption).textSelection(.enabled); Spacer() }.padding(14).frame(minHeight: 48)
            }
        }
        .onChange(of: state.settings.activation) { state.settingsChanged() }
        .onChange(of: state.selectedLayoutID) { state.cancel(); state.stopTraining() }
        .onChange(of: state.section) { state.cancel(); state.stopTraining() }
    }
    private var subtitle: String {
        switch state.section {
        case "Overview": "Your trackpad, with intention."
        case "Control Pad": "Explore the layout with a clearly labelled local preview."
        case "Templates": "42 starting points. Make each one your own."
        case "Drawn Gestures": "Three strokes to teach Trajecta a new path."
        default: "Fine-tune your control surface."
        }
    }
    @ViewBuilder private var content: some View {
        switch state.section {
        case "Overview": overview
        case "Control Pad": layoutPicker; SimulatorView(state: state)
        case "Sliders": layoutPicker; SliderEditor(state: state)
        case "Buttons": layoutPicker; ButtonEditor(state: state)
        case "Drawn Gestures": layoutPicker; GestureEditor(state: state)
        case "App Layouts": layouts
        case "Templates": templates
        case "Appearance": appearance
        case "Permissions": permissions
        case "Advanced": advanced
        default: about
        }
    }
    private var onboarding: some View {
        GroupBox {
            VStack(alignment: .leading,spacing: 12) {
                Label("Welcome to Trajecta",systemImage: "sparkle").font(.headline)
                Text("Hold your activation key, then touch a control zone. Release to return to normal. Global input is experimental on the built-in trackpad. Check Advanced for connection and test controls.")
                Text("Start with a simulated modifier in Control Pad. Real action execution is off. Request Accessibility only when you want to test posted keyboard or media events.").foregroundStyle(.secondary)
                HStack {
                    Button("Choose activation key") { state.section = "Advanced" }
                    Button("Try guided preview") { state.section = "Control Pad"; state.settings.onboardingComplete = true; state.save() }.buttonStyle(.borderedProminent).tint(.teal)
                    Button("Dismiss introduction") { state.settings.onboardingComplete = true; state.save() }
                }
            }.padding(10)
        }
    }
    private var overview: some View {
        VStack(alignment: .leading,spacing: 20) {
            HStack(alignment: .top,spacing: 20) {
                VStack(alignment: .leading,spacing: 16) {
                    Label("A MORE INTENTIONAL\nTRACKPAD.",systemImage: "sparkles")
                        .font(.system(size: 11,weight: .bold,design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(.mint.opacity(0.9))
                    Text("Make every gesture\nfeel effortless.")
                        .font(.system(size: 30,weight: .semibold,design: .rounded))
                        .tracking(-0.7)
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false,vertical: true)
                    Text("Shape your controls. Keep your flow.")
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.72))
                    Toggle("Enable Trajecta",isOn: $state.settings.enabled).onChange(of: state.settings.enabled) { state.settingsChanged() }
                        .tint(.mint)
                        .foregroundStyle(.white)
                    Button("Explore the control pad",systemImage: "arrow.up.right") { state.section = "Control Pad" }
                        .buttonStyle(.borderedProminent)
                        .tint(.teal)
                }.frame(maxWidth: .infinity,alignment: .leading)
                PadArtwork(layout: state.layout,respondsToHover: true)
                    .frame(width: 320,height: 220)
            }
            .padding(26)
            .background {
                RoundedRectangle(cornerRadius: 22)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.075, green: 0.16, blue: 0.19),
                                Color(red: 0.055, green: 0.095, blue: 0.13),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(alignment: .topTrailing) {
                        Circle()
                            .fill(Color.teal.opacity(0.12))
                            .frame(width: 210,height: 210)
                            .blur(radius: 38)
                            .offset(x: 55,y: -95)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(.white.opacity(0.12),lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.14),radius: 18,y: 9)
            }
            GroupBox("Status") {
                Grid(alignment: .leading,horizontalSpacing: 40,verticalSpacing: 14) {
                    row("Input backend", state.hardwareStatus)
                    row("Hardware sessions", "\(state.liveInteractions) contacts · \(state.liveReleases) releases")
                    row("Local touch source", state.publicBackend.devices.first?.name ?? "No AppKit contacts observed yet")
                    row("Activation",state.activationTitle)
                    row("Resolved app layout",state.activeLayout.name)
                    row("Preview layout",state.layout.name)
                    row("Accessibility",state.accessibility ? "Granted" : "Not granted")
                }.padding(16).frame(maxWidth: .infinity,alignment: .leading)
            }
        }
    }
    private func row(_ title: String,_ value: String) -> some View { GridRow { Text(title).foregroundStyle(.secondary); Text(value).textSelection(.enabled) } }
    private var layoutPicker: some View {
        Picker("Editing layout",selection: $state.selectedLayoutID) { ForEach(state.settings.layouts) { layout in Text(layout.name).tag(Optional(layout.id)) } }.frame(maxWidth: 420)
    }
    private var layouts: some View {
        VStack(alignment: .leading,spacing: 16) {
            layoutPicker
            TextField("Layout name",text: $state.layout.name)
            if state.editingIndex > 0 {
                TextField("Application bundle identifiers, separated by commas",text: Binding(get: { state.layout.bundleIDs.joined(separator: ", ") },set: { state.layout.bundleIDs = $0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }))
                Toggle("Enable application matching",isOn: $state.layout.enabled)
            } else { Text("The first layout is the global fallback. Application identifiers must match exactly.").font(.caption).foregroundStyle(.secondary) }
            Text("Frontmost application: \(state.frontmostBundle)").font(.caption).textSelection(.enabled)
            HStack {
                Button("New") { state.addTemplate(TrajectaCore.Layout(name: "Untitled")) }
                Button("Duplicate") { state.addTemplate(state.layout) }
                Button("Delete",role: .destructive) {
                    let index = state.editingIndex; state.selectedLayoutID = state.settings.layouts[0].id; state.settings.layouts.remove(at: index); state.save()
                }.disabled(state.editingIndex == 0)
                Button("Save") { state.save(); state.message = "Layout saved." }
                Spacer()
                Button("Import…") { state.importLayout() }
                Button("Export…") { state.exportLayout() }
            }
            Text("Imported actions are configuration only. Preview execution stays off by default. Application templates use editable keyboard mappings; bundle IDs and app-specific shortcuts may need adjustment.").font(.callout).foregroundStyle(.secondary)
        }.padding(22).background(.background,in: RoundedRectangle(cornerRadius: 16))
    }
    private var templates: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 190))],spacing: 16) {
            ForEach(TemplateLibrary.all) { template in
                VStack(alignment: .leading,spacing: 12) {
                    Image(systemName: template.bundleIDs.isEmpty ? "square.stack.3d.up" : "app").font(.title2).foregroundStyle(.teal)
                    Text(template.name).font(.headline)
                    Text("\(template.buttons.count) editable actions").font(.caption).foregroundStyle(.secondary)
                    Button("Use Template") { state.addTemplate(template) }
                }.frame(maxWidth: .infinity,alignment: .leading).padding(18).background(.background,in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }
    private var appearance: some View {
        Form {
            Picker("Overlay",selection: $state.settings.overlay) { ForEach(["Minimal Indicator","Full Control Pad","Hidden"],id: \.self) { Text($0) } }
            Picker("Position",selection: $state.settings.overlayPosition) { Text("Bottom of screen").tag("Bottom"); Text("Near pointer").tag("Pointer") }
            Text("The overlay never takes keyboard focus. It follows the screen containing the pointer and hides immediately on release. Transitions are immediate, including with Reduce Motion enabled.").foregroundStyle(.secondary)
        }.formStyle(.grouped).onChange(of: state.settings.overlay) { state.save(); state.updateOverlay() }.onChange(of: state.settings.overlayPosition) { state.save(); state.updateOverlay() }
    }
    private var permissions: some View {
        VStack(alignment: .leading,spacing: 20) {
            GroupBox("Accessibility") {
                VStack(alignment: .leading,spacing: 12) {
                    Text(state.accessibility ? "Granted" : "Not granted").font(.headline)
                    Text("Required for keyboard, text, media and scroll event posting. Simulator previews and layout editing need no permission.")
                    Button("Request Accessibility…") { state.requestAccessibility() }
                }.padding(12).frame(maxWidth: .infinity,alignment: .leading)
            }
            GroupBox("Input Monitoring") {
                VStack(alignment: .leading,spacing: 12) {
                    Text(state.inputMonitoring ? "Granted" : "Not granted").font(.headline)
                    Text("May be required for observing modifier changes outside Trajecta. Global modifier detection does not enable global touch capture.")
                    Button("Request Input Monitoring…") { state.requestInputMonitoring() }
                }.padding(12).frame(maxWidth: .infinity,alignment: .leading)
            }
            Button("Refresh permission status") { state.refreshPermissions() }
            Text("If macOS asks you to enable access manually, open System Settings → Privacy & Security and locate the relevant control. Labels may vary by macOS release. Restart Trajecta after changing permissions if necessary. No Screen Recording or Full Disk Access is requested.").foregroundStyle(.secondary)
        }
    }
    private var advanced: some View {
        VStack(alignment: .leading,spacing: 18) {
            Text("Activation key or combination").font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()),GridItem(.flexible())],alignment: .leading) {
                ForEach(ModifierKey.allCases) { key in
                    Toggle(key.title,isOn: Binding(get: { state.settings.activation.contains(key) },set: { selected in
                        if selected { state.settings.activation.insert(key) } else if state.settings.activation.count > 1 { state.settings.activation.remove(key) }
                    }))
                }
            }
            Text("All selected requirements must be held. Left and right keys are sampled separately. A 30-second safety lease requires release before reactivation.").font(.caption).foregroundStyle(.secondary)
            Label(state.held ? "Selected combination detected" : "Waiting for selected combination",systemImage: state.held ? "checkmark.circle.fill" : "keyboard").foregroundStyle(state.held ? .teal : .secondary)
            Divider()
            Text("Experimental input diagnostics").font(.headline)
            Toggle("Global built-in trackpad (experimental)", isOn: $state.globalEnabled)
                .onChange(of: state.globalEnabled) { state.restartHardware() }
            Text(state.hardwareStatus).textSelection(.enabled)
            Toggle("Test global input without executing actions", isOn: $state.hardwareTest)
                .onChange(of: state.hardwareTest) { state.cancel() }
            Text("Hardware contacts \(state.liveInteractions) · Modifier releases \(state.liveReleases)")
            Button("Restart global input") { state.restartHardware() }
            Text("Hold the modifier before touching. Lift before releasing to finish an action. Native pointer movement and clicks continue. Control Pad preview uses local input while focused.").foregroundStyle(.secondary)
            Button("Export privacy-safe diagnostics…") { state.exportDiagnostics() }
        }.padding(22).background(.background,in: RoundedRectangle(cornerRadius: 16))
    }
    private var about: some View {
        VStack(alignment: .leading,spacing: 16) {
            Image(systemName: "point.topleft.down.to.point.bottomright.curvepath").font(.system(size: 64,weight: .light)).foregroundStyle(.teal)
            Text("Trajecta").font(.largeTitle.weight(.semibold))
            Text("Every gesture has a path.").font(.title3).foregroundStyle(.secondary)
            Text("0.1 · Development milestone\nNative Swift 6 · macOS 14+ · MIT License")
            GroupBox("Software Updates") {
                VStack(alignment: .leading,spacing: 12) {
                    HStack(spacing: 10) {
                        Button("Check for Updates",systemImage: "arrow.clockwise") {
                            updateChecker.checkForUpdates()
                        }
                        .disabled(updateChecker.isChecking || updateChecker.isDownloading)

                        if updateChecker.isChecking || updateChecker.isDownloading {
                            ProgressView()
                                .controlSize(.small)
                        }

                        if updateChecker.isUpdateAvailable, updateChecker.downloadAssetName != nil {
                            Button("Download \(updateChecker.releaseVersion ?? "Update")",systemImage: "arrow.down.circle") {
                                updateChecker.downloadUpdate()
                            }
                            .disabled(updateChecker.isChecking || updateChecker.isDownloading)
                        }

                        if let downloadedFile = updateChecker.downloadedFile {
                            Button("Show in Finder",systemImage: "folder") {
                                NSWorkspace.shared.activateFileViewerSelecting([downloadedFile])
                            }
                        }
                    }

                    Text(updateChecker.statusMessage)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)

                    if let releaseNotes = updateChecker.releaseNotes, !releaseNotes.isEmpty {
                        Text("Release notes")
                            .font(.headline)
                        ScrollView {
                            Text(releaseNotes)
                                .frame(maxWidth: .infinity,alignment: .leading)
                                .textSelection(.enabled)
                        }
                        .frame(maxHeight: 140)
                        .padding(10)
                        .background(.quaternary.opacity(0.35),in: RoundedRectangle(cornerRadius: 10))
                    }

                    Text("Checks run only when you click. Downloads go to Downloads and are never installed automatically.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity,alignment: .leading)
            }
            Divider()
            Text("Local by design. No account, subscription, analytics, telemetry, or raw touch history. Layouts and normalized training samples stay in ~/Library/Application Support/Trajecta/.")
            Text("This build is not ready for a public hardware release. Global input is experimental and limited to the tested Mac and OS build. See README and Docs for the exact scope.").foregroundStyle(.secondary)
        }.padding(24)
    }
}
