import SwiftUI
import TrajectaCore
struct SliderEditor: View {
    @Bindable var state: AppState
    var body: some View {
        ForEach(SliderSide.allCases) { side in
            let config = Binding<SliderConfiguration>(get: { state.layout.slider(side) },set: { state.layout.setSlider(side,$0); state.save() })
            GroupBox("\(side.rawValue.capitalized) slider") {
                VStack(alignment: .leading,spacing: 14) {
                    Toggle("Enabled",isOn: config.enabled)
                    Picker("Action",selection: config.actionID) {
                        ForEach(ActionCatalog.sliderActions,id: \.self) { id in Text(id + (ActionCatalog.sliderAvailable(id) ? "" : " — unavailable")).tag(id) }
                    }
                    slider("Zone width",value: config.width,range: 0.05...0.3)
                    slider("Sensitivity",value: config.sensitivity,range: 0.1...5)
                    slider("Minimum",value: Binding(get: { config.wrappedValue.minimum },set: { config.wrappedValue.minimum = min($0,config.wrappedValue.maximum-0.01) }),range: 0...0.99)
                    slider("Maximum",value: Binding(get: { config.wrappedValue.maximum },set: { config.wrappedValue.maximum = max($0,config.wrappedValue.minimum+0.01) }),range: 0.01...1)
                    slider("Step (0 = smooth)",value: config.step,range: 0...0.25)
                    HStack { Toggle("Invert direction",isOn: config.inverted); Toggle("Request haptic ticks",isOn: config.haptics) }
                    Text("Movement is relative to the range midpoint at touch-down. Hardware haptic feedback is best-effort via AppKit; availability is not guaranteed.").font(.caption).foregroundStyle(.secondary)
                }.padding(14)
            }
        }
    }
    private func slider(_ title: String,value: Binding<Double>,range: ClosedRange<Double>) -> some View {
        HStack { Text(title).frame(width: 145,alignment: .leading); Slider(value: value,in: range); Text(value.wrappedValue,format: .number.precision(.fractionLength(2))).monospacedDigit().frame(width: 42) }
    }
}
struct ActionEditor: View {
    @Binding var action: Action
    var body: some View {
        VStack(alignment: .leading,spacing: 8) {
            Picker("Action",selection: Binding(get: { action.id },set: { action = ActionCatalog.action($0) })) {
                ForEach(ActionCatalog.all) { action in Text(action.name).tag(action.id) }
            }
            if [.openURL,.openFile,.openApplication,.text,.shortcut].contains(action.kind) {
                TextField(action.kind == .shortcut ? "Trusted local Shortcut name" : "Value / absolute path",text: $action.argument)
                if action.kind == .shortcut { Text("Only assign Shortcuts you trust. A Shortcut can modify files or send data.").font(.caption).foregroundStyle(.secondary) }
            }
            if action.id == "customKey" {
                Stepper("Virtual key code: \(action.keyCode ?? 0)",value: Binding(get: { Int(action.keyCode ?? 0) },set: { action.keyCode = UInt16($0) }),in: 0...127)
                HStack { ForEach(["command","option","control","shift"],id: \.self) { modifier in
                    Toggle(modifier,isOn: Binding(get: { action.modifiers.contains(modifier) },set: { value in if value { action.modifiers.append(modifier) } else { action.modifiers.removeAll { $0 == modifier } } }))
                } }
            }
            Text(ActionAvailabilityChecker.check(action).reason).font(.caption).foregroundStyle(.secondary)
        }
    }
}
struct ButtonEditor: View {
    @Bindable var state: AppState
    @State private var draggedID: UUID?
    var body: some View {
        VStack(alignment: .leading,spacing: 16) {
            HStack {
                Text("\(state.layout.buttons.count) of 8 buttons").font(.headline)
                Spacer()
                Button("Add Button",systemImage: "plus") { state.layout.buttons.append(PadButton(ActionCatalog.action("copy"))); state.save() }.disabled(state.layout.buttons.count >= 8)
            }
            Text("Drag a row by its handle to reorder, or use the arrow buttons. Widths apply when there are three or fewer buttons.").font(.caption).foregroundStyle(.secondary)
            ForEach(Array(state.layout.buttons.enumerated()),id: \.element.id) { index,button in
                let binding = Binding<PadButton>(get: { state.layout.buttons.first { $0.id == button.id } ?? button },set: { new in if let i = state.layout.buttons.firstIndex(where: { $0.id == button.id }) { state.layout.buttons[i] = new; state.save() } })
                GroupBox {
                    VStack(alignment: .leading,spacing: 12) {
                        HStack {
                            Image(systemName: "line.3.horizontal").foregroundStyle(.secondary).draggable(button.id.uuidString)
                            TextField("Label",text: binding.label)
                            TextField("SF Symbol",text: binding.icon).frame(width: 150)
                            Button { move(index,-1) } label: { Image(systemName: "arrow.up") }.disabled(index == 0)
                            Button { move(index,1) } label: { Image(systemName: "arrow.down") }.disabled(index == state.layout.buttons.count-1)
                            Button(role: .destructive) { state.layout.buttons.remove(at: index); state.save() } label: { Image(systemName: "trash") }.disabled(state.layout.buttons.count == 1)
                        }
                        ActionEditor(action: Binding(
                            get: { binding.wrappedValue.action },
                            set: { new in
                                var b = binding.wrappedValue
                                if b.label == b.action.name { b.label = new.name }
                                if b.icon == b.action.icon { b.icon = new.icon }
                                if b.action.id != new.id { b.allowGlobal = false }
                                b.action = new
                                binding.wrappedValue = b
                            }
                        ))
                        if [.openURL,.openFile,.openApplication,.text,.shortcut].contains(binding.wrappedValue.action.kind) {
                            Toggle("Allow globally",isOn: binding.allowGlobal)
                            Text("Allows this action to run outside Trajecta while your activation key is held. Imported layouts turn this off.").font(.caption).foregroundStyle(.secondary)
                        }
                        if state.layout.buttons.count <= 3 { HStack { Text("Relative width"); Slider(value: binding.width,in: 0.25...3) } }
                    }.padding(12)
                }.dropDestination(for: String.self) { items,_ in
                    guard let raw = items.first, let id = UUID(uuidString: raw), let source = state.layout.buttons.firstIndex(where: { $0.id == id }), source != index else { return false }
                    let moved = state.layout.buttons.remove(at: source); state.layout.buttons.insert(moved,at: index); state.save(); return true
                }
            }
        }
    }
    private func move(_ index: Int,_ offset: Int) { state.layout.buttons.swapAt(index,index+offset); state.save() }
}
struct GestureEditor: View {
    @Bindable var state: AppState
    var body: some View {
        VStack(alignment: .leading,spacing: 16) {
            TextField("Gesture name",text: $state.trainingName)
            ActionEditor(action: $state.trainingAction)
            HStack {
                Button(state.training ? "Restart training" : "Train a gesture") { state.retrainingID = nil; state.publicCapture = false; state.beginTraining() }.buttonStyle(.borderedProminent).tint(.teal)
                if state.training { Button("Cancel") { state.stopTraining() } }
            }
            if state.training { SimulatorView(state: state) }
            GroupBox("Recognition safety") {
                VStack {
                    HStack { Text("Confidence"); Slider(value: $state.layout.confidence,in: 0.5...1); Text(state.layout.confidence,format: .percent.precision(.fractionLength(0))) }
                    HStack { Text("Match margin"); Slider(value: $state.layout.margin,in: 0...0.4); Text(state.layout.margin,format: .percent.precision(.fractionLength(0))) }
                }.padding(12)
            }.onChange(of: state.layout.confidence) { state.save() }.onChange(of: state.layout.margin) { state.save() }
            if state.layout.gestures.isEmpty { ContentUnavailableView("Your first gesture starts here",systemImage: "scribble.variable",description: Text("Train three consistent samples. Very short or ambiguous strokes never execute actions.")) }
            ForEach(state.layout.gestures) { gesture in
                HStack(spacing: 16) {
                    GestureThumbnail(points: gesture.samples.first ?? []).frame(width: 70,height: 50)
                    VStack(alignment: .leading) { Text(gesture.name).font(.headline); Text(gesture.action.name).font(.caption).foregroundStyle(.secondary) }
                    Spacer()
                    Button("Retrain") {
                        state.trainingName = gesture.name; state.trainingAction = gesture.action
                        state.retrainingID = gesture.id; state.publicCapture = false; state.beginTraining()
                    }
                    Button("Delete",role: .destructive) { state.layout.gestures.removeAll { $0.id == gesture.id }; state.save() }
                }.padding(14).background(.background,in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}
struct GestureThumbnail: View {
    let points: [Point]
    var body: some View {
        GeometryReader { geometry in Path { path in
            for (index,p) in points.enumerated() {
                let point = CGPoint(x: p.x*geometry.size.width,y: (1-p.y)*geometry.size.height)
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
        }.stroke(.teal,style: StrokeStyle(lineWidth: 2,lineCap: .round,lineJoin: .round)) }
    }
}
