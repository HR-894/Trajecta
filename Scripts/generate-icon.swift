import AppKit
import Foundation
// Original vector mark: a controlled path entering and leaving a rounded surface.
let root = URL(fileURLWithPath: CommandLine.arguments[1])
let iconset = root.appendingPathComponent("Resources/AppIcon.iconset")
let assets = root.appendingPathComponent("Resources/Assets.xcassets/AppIcon.appiconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
var entries: [[String:String]] = []
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let context = NSGraphicsContext.current!.cgContext
        context.scaleBy(x: CGFloat(pixels)/1024,y: CGFloat(pixels)/1024)
        NSColor(calibratedRed: 0.05,green: 0.13,blue: 0.16,alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: 60,y: 60,width: 904,height: 904),xRadius: 200,yRadius: 200).fill()
        NSColor(calibratedRed: 0.17,green: 0.35,blue: 0.38,alpha: 1).setStroke()
        let pad = NSBezierPath(roundedRect: NSRect(x: 200,y: 260,width: 624,height: 504),xRadius: 80,yRadius: 80)
        pad.lineWidth = 16; pad.stroke()
        let line = NSBezierPath(); line.move(to: NSPoint(x: 280,y: 360)); line.curve(to: NSPoint(x: 735,y: 660),controlPoint1: NSPoint(x: 590,y: 270),controlPoint2: NSPoint(x: 380,y: 750))
        NSColor(calibratedRed: 0.35,green: 0.93,blue: 0.79,alpha: 1).setStroke(); line.lineWidth = 48; line.lineCapStyle = .round; line.stroke()
        NSColor.white.setFill(); NSBezierPath(ovalIn: NSRect(x: 697,y: 622,width: 76,height: 76)).fill()
        NSGraphicsContext.restoreGraphicsState()
        let filename = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        let png = bitmap.representation(using: .png,properties: [:])!
        try png.write(to: iconset.appendingPathComponent(filename))
        try png.write(to: assets.appendingPathComponent(filename))
        entries.append(["idiom":"mac","size":"\(size)x\(size)","scale":"\(scale)x","filename":filename])
    }
}
let contents: [String:Any] = ["images":entries,"info":["author":"Trajecta","version":1]]
try JSONSerialization.data(withJSONObject: contents,options: [.prettyPrinted,.sortedKeys]).write(to: assets.appendingPathComponent("Contents.json"))
