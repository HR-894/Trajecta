import AppKit
import SwiftUI
import TrajectaCore
@MainActor final class OverlayCoordinator {
    private var panel: NSPanel?
    func show(live: Bool, layout: TrajectaCore.Layout, path: [Point], message: String, full: Bool, nearPointer: Bool) {
        if panel == nil {
            let p = NSPanel(contentRect: .zero, styleMask: [.borderless,.nonactivatingPanel], backing: .buffered, defer: false)
            p.level = .floating; p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = true
            p.ignoresMouseEvents = true; p.hidesOnDeactivate = false
            p.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
            panel = p
        }
        guard let panel, let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main else { return }
        let size = NSSize(width: 390, height: full ? 250 : 80)
        let visible = screen.visibleFrame
        let desired = nearPointer ? NSPoint(x: NSEvent.mouseLocation.x+20,y: NSEvent.mouseLocation.y-size.height-20) : NSPoint(x: visible.midX-size.width/2,y: visible.minY+25)
        let origin = NSPoint(x: max(visible.minX,min(visible.maxX-size.width,desired.x)),y: max(visible.minY,min(visible.maxY-size.height,desired.y)))
        panel.setFrame(NSRect(origin: origin,size: size), display: true)
        panel.contentView = NSHostingView(rootView: VStack(spacing: 12) {
            Text(live ? "TRAJECTA · BUILT-IN TRACKPAD" : "TRAJECTA · LOCAL PREVIEW").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            if full { PadArtwork(layout: layout, path: path).frame(height: 145) }
            Text(message).font(.caption).lineLimit(2)
        }.padding(16).frame(width: size.width,height: size.height).background(.regularMaterial,in: RoundedRectangle(cornerRadius: 18)))
        panel.orderFrontRegardless()
    }
    func hide() { panel?.orderOut(nil) }
}
