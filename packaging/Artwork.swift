// SPDX-License-Identifier: GPL-3.0-only
// Render the app icon and the Finder backdrop with the system's own drawing APIs.
import AppKit

func color(_ r: Int, _ g: Int, _ b: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(r)/255, green: CGFloat(g)/255, blue: CGFloat(b)/255, alpha: a)
}

func render(_ width: Int, _ height: Int, scale: CGFloat, path: String, draw: () -> Void) throws {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: NSRect(x:x,y:y,width:w,height:h), xRadius:r, yRadius:r)
}
func icon() {
    let tile = box(90,90,844,844,194)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = color(6,32,85,0.33)
    shadow.shadowOffset = NSSize(width:0,height:-15)
    shadow.shadowBlurRadius = 26
    shadow.set()
    color(12,72,166).setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(colors: [color(12,45,131),color(14,99,221),color(48,210,221)])!.draw(in:tile, angle:55)
    tile.lineWidth = 7
    NSColor.white.withAlphaComponent(0.32).setStroke()
    tile.stroke()
    NSColor.white.setFill()
    box(197,353,630,386,51).fill()
    let screen = box(233,402,558,301,22)
    NSGradient(colors: [color(9,34,99),color(38,83,187),color(70,167,235)])!.draw(in:screen,angle:55)
    NSGraphicsContext.saveGraphicsState()
    screen.addClip()
    let arc = NSBezierPath(ovalIn: NSRect(x:130,y:130,width:800,height:426))
    NSGradient(colors:[color(115,255,226),color(22,171,226)])!.draw(in:arc,angle:160)
    let hill = NSBezierPath(ovalIn: NSRect(x:400,y:134,width:695,height:470))
    NSGradient(colors:[color(40,108,237),color(94,245,241)])!.draw(in:hill,angle:75)
    NSGraphicsContext.restoreGraphicsState()
    NSColor.white.setFill()
    box(473,287,78,91,10).fill()
    box(392,274,240,31,15).fill()
    color(67,255,209).setFill()
    NSBezierPath(ovalIn:NSRect(x:708,y:256,width:67,height:67)).fill()
}

func backdrop() {
    NSGradient(colors:[color(224,239,252),color(248,252,255)])!.draw(in:NSRect(x:0,y:0,width:640,height:350),angle:80)
    func center(_ text: String, y: CGFloat, size: CGFloat, weight: NSFont.Weight, ink: NSColor) {
        let string = NSAttributedString(string:text,attributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:ink])
        string.draw(at:NSPoint(x:320-string.size().width/2,y:y))
    }
    center("DisplayLid", y:282, size:27, weight:.bold, ink:color(17,49,94))
    center("拖入「应用程序」后打开   ·   Drag to Applications, then open", y:250, size:14, weight:.medium, ink:color(45,78,119))
    let line = NSBezierPath()
    line.move(to:NSPoint(x:279,y:166))
    line.line(to:NSPoint(x:358,y:166))
    line.move(to:NSPoint(x:340,y:184))
    line.line(to:NSPoint(x:358,y:166))
    line.line(to:NSPoint(x:340,y:148))
    line.lineWidth=5
    line.lineJoinStyle = .round
    line.lineCapStyle = .round
    color(25,111,212).setStroke()
    line.stroke()
    center("APPLE SILICON     /     macOS 13+", y:26, size:11, weight:.semibold, ink:color(74,103,141))
}

let dir = "build/DisplayLid.iconset"
try FileManager.default.createDirectory(atPath:dir,withIntermediateDirectories:true)
for size in [16,32,128,256,512] {
    for factor in 1...2 {
        let px = size * factor
        let suffix = factor == 1 ? "" : "@2x"
        try render(px,px,scale:CGFloat(px)/1024,path:"\(dir)/icon_\(size)x\(size)\(suffix).png",draw:icon)
    }
}
try render(640,350,scale:1,path:"build/background.png",draw:backdrop)
try render(1280,700,scale:2,path:"build/background@2x.png",draw:backdrop)
