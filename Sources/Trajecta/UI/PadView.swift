import SwiftUI
import AppKit
import TrajectaCore
struct PadArtwork: View {
    let layout: TrajectaCore.Layout
    var path: [Point] = []
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                RoundedRectangle(cornerRadius: 22).fill(.quaternary.opacity(0.5))
                RoundedRectangle(cornerRadius: 22).stroke(.secondary.opacity(0.3),lineWidth: 1)
                if layout.left.enabled { zone("\(layout.left.actionID)", width: geometry.size.width*layout.left.width,height: geometry.size.height*0.68).position(x: geometry.size.width*layout.left.width/2,y: geometry.size.height*0.52) }
                if layout.right.enabled { zone(layout.right.actionID,width: geometry.size.width*layout.right.width,height: geometry.size.height*0.68).position(x: geometry.size.width*(1-layout.right.width/2),y: geometry.size.height*0.52) }
                if layout.bottom.enabled { zone(layout.bottom.actionID,width: geometry.size.width*0.65,height: geometry.size.height*layout.bottom.width).position(x: geometry.size.width/2,y: geometry.size.height*(1-layout.bottom.width/2)) }
                VStack {
                    HStack(spacing: 4) {
                        ForEach(layout.buttons) { button in
                            Label(button.label,systemImage: button.icon).labelStyle(.iconOnly)
                                .frame(width: buttonWidth(button, available: geometry.size.width-14), height: geometry.size.height*0.12)
                                .background(.teal.opacity(0.12),in: RoundedRectangle(cornerRadius: 8))
                                .help(button.label).accessibilityLabel(button.label)
                        }
                    }.padding(7)
                    Spacer()
                    Image(systemName: "point.topleft.down.to.point.bottomright.curvepath").font(.system(size: 32,weight: .light)).foregroundStyle(.teal.opacity(0.4))
                    Text("DRAW YOUR PATH").font(.system(size: 9,weight: .medium,design: .monospaced)).tracking(2).foregroundStyle(.secondary)
                    Spacer()
                }
                Path { p in
                    for (index,point) in path.enumerated() {
                        let location = CGPoint(x: point.x*geometry.size.width,y: (1-point.y)*geometry.size.height)
                        if index == 0 { p.move(to: location) } else { p.addLine(to: location) }
                    }
                }.stroke(.teal,style: StrokeStyle(lineWidth: 3,lineCap: .round,lineJoin: .round))
            }
        }
    }
    private func buttonWidth(_ button: PadButton, available: CGFloat) -> CGFloat {
        let total = layout.buttons.count <= 3 ? layout.buttons.map(\.width).reduce(0,+) : Double(layout.buttons.count)
        let weight = layout.buttons.count <= 3 ? button.width : 1
        return max(0, available-CGFloat(layout.buttons.count-1)*4) * weight / total
    }
    private func zone(_ title: String,width: CGFloat,height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 10).fill(.teal.opacity(0.1)).frame(width: max(0,width-8),height: height)
            .overlay { Text(title).font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(.secondary).padding(4) }
    }
}
struct PadCapture: NSViewRepresentable {
    @Bindable var state: AppState
    func makeNSView(context: Context) -> CaptureView { let view = CaptureView(); view.state = state; view.allowedTouchTypes = [.indirect]; view.wantsRestingTouches = true; return view }
    func updateNSView(_ view: CaptureView,context: Context) { view.state = state }
}
@MainActor final class CaptureView: NSView {
    weak var state: AppState?
    private var identifiers: [AnyHashable:Int] = [:]
    private var nextID = 10
    private var mouseDownActive = false
    override var acceptsFirstResponder: Bool { true }
    private func point(_ event: NSEvent) -> Point {
        let p = convert(event.locationInWindow,from: nil)
        return Point(min(1,max(0,p.x/max(1,bounds.width))),min(1,max(0,p.y/max(1,bounds.height))))
    }
    override func mouseDown(with event: NSEvent) {
        guard let state, !state.publicCapture else { super.mouseDown(with: event); return }
        mouseDownActive = true
        if state.training { state.trainingPath = []; state.captureTraining(point(event),ended: false) }
        else { sendMouse(event,phase: .began) }
    }
    override func mouseDragged(with event: NSEvent) {
        guard mouseDownActive else { return }
        if state?.training == true { state?.captureTraining(point(event),ended: false) } else { sendMouse(event,phase: .moved) }
    }
    override func mouseUp(with event: NSEvent) {
        guard mouseDownActive else { return }; mouseDownActive = false
        if state?.training == true { state?.captureTraining(point(event),ended: true) } else { sendMouse(event,phase: .ended) }
    }
    private func sendMouse(_ event: NSEvent,phase: ContactPhase) {
        state?.simulator.receive(TouchFrame(timestamp: event.timestamp, contacts: [Contact(id: 1,point: point(event),phase: phase)]))
    }
    override func touchesBegan(with event: NSEvent) { receive(event) }
    override func touchesMoved(with event: NSEvent) { receive(event) }
    override func touchesEnded(with event: NSEvent) { receive(event) }
    override func touchesCancelled(with event: NSEvent) { receive(event) }
    private func receive(_ event: NSEvent) {
        guard state?.publicCapture == true else { return }
        let touches = event.touches(matching: .any,in: self)
        var contacts: [Contact] = []
        for touch in touches {
            guard let identity = touch.identity as? NSObject else { continue }
            let key = AnyHashable(identity)
            if identifiers[key] == nil { nextID += 1; identifiers[key] = nextID }
            let phase: ContactPhase
            switch touch.phase { case .began: phase = .began; case .ended: phase = .ended; case .cancelled: phase = .cancelled; case .moved: phase = .moved; default: phase = .stationary }
            contacts.append(Contact(id: identifiers[key]!,point: Point(touch.normalizedPosition.x,touch.normalizedPosition.y),phase: phase))
            if phase == .ended || phase == .cancelled { identifiers.removeValue(forKey: key) }
        }
        state?.publicBackend.receive(TouchFrame(timestamp: event.timestamp,contacts: contacts))
    }
}
struct SimulatorView: View {
    @Bindable var state: AppState
    var body: some View {
        VStack(alignment: .leading,spacing: 16) {
            HStack {
                Label(state.publicCapture ? "PUBLIC VIEW-LOCAL INPUT" : "SIMULATOR · MOUSE INPUT",systemImage: state.publicCapture ? "hand.draw" : "cursorarrow.motionlines").font(.caption.weight(.semibold)).foregroundStyle(.teal)
                Spacer()
                if !state.training { Toggle("Simulate held modifier",isOn: $state.simulateHold).toggleStyle(.switch).onChange(of: state.simulateHold) { state.updateSimulationHold() } }
            }
            ZStack { PadArtwork(layout: state.layout,path: state.training ? state.trainingPath : state.lastPath); PadCapture(state: state) }.frame(height: 320)
            Text(state.training ? "Draw the same one-stroke shape three times with your mouse. \(state.trainingSamples.count)/3 samples captured." : "Hold \(state.activationTitle) before touching, or enable the simulated modifier. Drag an edge, tap a top button, or draw in the centre.").font(.callout).foregroundStyle(.secondary)
            if !state.training {
                Toggle("Use AppKit touches inside this view (experimental local test)",isOn: $state.publicCapture).onChange(of: state.publicCapture) { state.cancel() }
                Toggle("Execute real actions during this preview",isOn: $state.executeActions)
                Text("Real actions target the currently focused app, including Trajecta. Keep this off while configuring. Global actions pause while this preview has focus.").font(.caption).foregroundStyle(.secondary)
            }
        }.padding(22).background(.background,in: RoundedRectangle(cornerRadius: 18))
    }
}
