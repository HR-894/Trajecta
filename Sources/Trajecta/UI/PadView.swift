import SwiftUI
import AppKit
import TrajectaCore
struct PadArtwork: View {
    let layout: TrajectaCore.Layout
    var path: [Point] = []
    var respondsToHover = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var glowIsMoving = false
    @State private var isHovered = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.black.opacity(0.42))
                    .blur(radius: 12)
                    .offset(y: 10)

                RoundedRectangle(cornerRadius: 24)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.08, green: 0.15, blue: 0.19),
                                Color(red: 0.035, green: 0.075, blue: 0.10),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.teal.opacity(0.28), .clear],
                            center: .center,
                            startRadius: 2,
                            endRadius: max(geometry.size.width, geometry.size.height) * 0.62
                        )
                    )
                    .frame(width: geometry.size.width * 0.8, height: geometry.size.height * 0.8)
                    .offset(
                        x: geometry.size.width * (glowIsMoving ? 0.24 : -0.2),
                        y: geometry.size.height * (glowIsMoving ? -0.2 : 0.18)
                    )
                    .blur(radius: 10)

                RoundedRectangle(cornerRadius: 24)
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.12), .clear, .black.opacity(0.12)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                if layout.left.enabled {
                    zone(layout.left.actionID, width: geometry.size.width * layout.left.width, height: geometry.size.height * 0.68)
                        .position(x: geometry.size.width * layout.left.width / 2, y: geometry.size.height * 0.52)
                }
                if layout.right.enabled {
                    zone(layout.right.actionID, width: geometry.size.width * layout.right.width, height: geometry.size.height * 0.68)
                        .position(x: geometry.size.width * (1 - layout.right.width / 2), y: geometry.size.height * 0.52)
                }
                if layout.bottom.enabled {
                    zone(layout.bottom.actionID, width: geometry.size.width * 0.65, height: geometry.size.height * layout.bottom.width)
                        .position(x: geometry.size.width / 2, y: geometry.size.height * (1 - layout.bottom.width / 2))
                }

                VStack {
                    HStack(spacing: 4) {
                        ForEach(layout.buttons) { button in
                            Label(button.label,systemImage: button.icon).labelStyle(.iconOnly)
                                .frame(width: buttonWidth(button, available: geometry.size.width-14), height: geometry.size.height*0.12)
                                .background(
                                    LinearGradient(
                                        colors: [.white.opacity(0.15), .white.opacity(0.045)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    in: RoundedRectangle(cornerRadius: 8)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(.white.opacity(0.16), lineWidth: 0.7)
                                }
                                .foregroundStyle(Color.white.opacity(0.88))
                                .help(button.label).accessibilityLabel(button.label)
                        }
                    }.padding(7)
                    Spacer()
                    Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                        .font(.system(size: 32,weight: .light))
                        .foregroundStyle(Color.teal.opacity(0.72))
                        .shadow(color: .teal.opacity(0.55), radius: 12)
                    Text("DRAW YOUR PATH")
                        .font(.system(size: 9,weight: .medium,design: .monospaced))
                        .tracking(2)
                        .foregroundStyle(.white.opacity(0.58))
                    Spacer()
                }

                let trail = Path { p in
                    for (index,point) in path.enumerated() {
                        let location = CGPoint(x: point.x*geometry.size.width,y: (1-point.y)*geometry.size.height)
                        if index == 0 { p.move(to: location) } else { p.addLine(to: location) }
                    }
                }
                trail.stroke(.teal.opacity(0.42),style: StrokeStyle(lineWidth: 10,lineCap: .round,lineJoin: .round))
                    .blur(radius: 5)
                trail.stroke(
                    LinearGradient(colors: [.white, .mint, .teal], startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: 3,lineCap: .round,lineJoin: .round)
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .background {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color(red: 0.07, green: 0.12, blue: 0.15))
                    .padding(.horizontal, 1)
                    .padding(.top, 5)
                    .blur(radius: 2)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 24)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.4), .teal.opacity(0.34), .white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 5)
            .onAppear {
                guard !reduceMotion else { return }
                glowIsMoving = true
            }
            .onChange(of: reduceMotion) {
                glowIsMoving = !reduceMotion
                if reduceMotion { isHovered = false }
            }
            .onHover { hovering in
                guard respondsToHover, !reduceMotion else { return }
                isHovered = hovering
            }
            .animation(
                reduceMotion ? nil : .easeInOut(duration: 5).repeatForever(autoreverses: true),
                value: glowIsMoving
            )
            .offset(y: isHovered && !reduceMotion ? -3 : 0)
            .shadow(color: .teal.opacity(isHovered && !reduceMotion ? 0.22 : 0), radius: 14, x: 0, y: 7)
            .animation(
                reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.72),
                value: isHovered
            )
        }
    }
    private func buttonWidth(_ button: PadButton, available: CGFloat) -> CGFloat {
        let total = layout.buttons.count <= 3 ? layout.buttons.map(\.width).reduce(0,+) : Double(layout.buttons.count)
        let weight = layout.buttons.count <= 3 ? button.width : 1
        return max(0, available-CGFloat(layout.buttons.count-1)*4) * weight / total
    }
    private func zone(_ title: String,width: CGFloat,height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(.white.opacity(0.055))
            .frame(width: max(0,width-8),height: height)
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(.teal.opacity(0.25), lineWidth: 0.8)
            }
            .overlay {
                Text(title)
                    .font(.system(size: 9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(4)
            }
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
