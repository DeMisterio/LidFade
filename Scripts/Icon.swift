import AppKit

func drawIcon(_ size: Int) -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                  isPlanar: false, colorSpaceName: .deviceRGB,
                                  bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    let scale = CGFloat(size) / 1024
    context.cgContext.scaleBy(x: scale, y: scale)
    let square = NSBezierPath(roundedRect: NSRect(x: 96, y: 96, width: 832, height: 832),
                              xRadius: 188, yRadius: 188)
    let night = NSColor(srgbRed: 0.1, green: 0.09, blue: 0.24, alpha: 1)
    let dusk = NSColor(srgbRed: 0.44, green: 0.31, blue: 0.72, alpha: 1)
    let peach = NSColor(srgbRed: 1, green: 0.57, blue: 0.39, alpha: 1)
    let sun = NSColor(srgbRed: 1, green: 0.90, blue: 0.62, alpha: 1)
    NSGradient(colors: [night, dusk, peach])!.draw(in: square, angle: -65)
    square.addClip()
    NSColor.white.withAlphaComponent(0.27).setStroke()
    square.lineWidth = 9
    square.stroke()
    let center = NSPoint(x: 538, y: 432)
    sun.setFill()
    NSBezierPath(ovalIn: NSRect(x: 414, y: 308, width: 248, height: 248)).fill()
    for i in 0...6 {
        let arc = CGFloat(i) * .pi / 6
        let beam = NSBezierPath()
        beam.move(to: NSPoint(x: center.x + cos(arc)*180, y: center.y + sin(arc)*180))
        beam.line(to: NSPoint(x: center.x + cos(arc)*230, y: center.y + sin(arc)*230))
        beam.lineWidth = 31
        beam.lineCapStyle = .round
        sun.setStroke()
        beam.stroke()
    }
    let base = NSBezierPath(rect: NSRect(x: 90, y: 80, width: 844, height: 301))
    NSGradient(starting: night, ending: dusk)!.draw(in: base, angle: 90)
    let hinge = NSBezierPath()
    hinge.move(to: NSPoint(x: 218, y: 694))
    hinge.line(to: NSPoint(x: 277, y: 390))
    hinge.curve(to: NSPoint(x: 308, y: 364), controlPoint1: NSPoint(x: 280, y: 372),
                controlPoint2: NSPoint(x: 290, y: 364))
    hinge.line(to: NSPoint(x: 804, y: 364))
    hinge.lineWidth = 51
    hinge.lineCapStyle = .round
    NSColor.white.setStroke()
    hinge.stroke()
    NSGraphicsContext.restoreGraphicsState()
    return bitmap.representation(using: .png, properties: [:])!
}

let destination = URL(fileURLWithPath: CommandLine.arguments[1])
for width in [16, 32, 128, 256, 512] {
    for multiplier in [1, 2] {
        let name = "icon_\(width)x\(width)" + (multiplier == 2 ? "@2x" : "") + ".png"
        try drawIcon(width * multiplier).write(to: destination.appendingPathComponent(name))
    }
}
