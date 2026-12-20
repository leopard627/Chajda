import AppKit

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor {
  NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1)
}
func render(_ n: Int) -> Data {
  let bmp = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bmp)
  let trans = NSAffineTransform()
  trans.scale(by: CGFloat(n) / 1024)
  trans.concat()
  let bg = NSBezierPath(
    roundedRect: NSRect(x: 86, y: 86, width: 852, height: 852), xRadius: 202, yRadius: 202)
  NSGraphicsContext.saveGraphicsState()
  let shadow = NSShadow()
  shadow.shadowOffset = NSSize(width: 0, height: -13)
  shadow.shadowBlurRadius = 22
  shadow.shadowColor = .black.withAlphaComponent(0.23)
  shadow.set()
  color(0, 105, 87).setFill()
  bg.fill()
  NSGraphicsContext.restoreGraphicsState()
  NSGradient(colors: [color(30, 193, 151), color(2, 137, 113), color(0, 88, 80)])!.draw(
    in: bg, angle: -68)
  func line(_ pts: [(Int, Int)], _ w: CGFloat, _ ink: NSColor) {
    let path = NSBezierPath()
    for (i, p) in pts.enumerated() {
      let pt = NSPoint(x: p.0, y: p.1)
      if i == 0 { path.move(to: pt) } else { path.line(to: pt) }
    }
    ink.setStroke()
    path.lineCapStyle = .round
    path.lineJoinStyle = .round
    path.lineWidth = w
    path.stroke()
  }
  let pale = color(244, 255, 249)
  line([(627, 404), (782, 247)], 105, pale)
  let lens = NSBezierPath(ovalIn: NSRect(x: 230, y: 329, width: 469, height: 469))
  color(0, 95, 86).withAlphaComponent(0.34).setFill()
  lens.fill()
  pale.setStroke()
  lens.lineWidth = 75
  lens.stroke()
  line([(411, 665), (517, 665)], 37, color(255, 216, 117))
  line([(352, 588), (576, 588)], 42, pale)
  line([(465, 586), (465, 546), (365, 463)], 44, pale)
  line([(465, 546), (567, 463)], 44, pale)
  NSGraphicsContext.restoreGraphicsState()
  return bmp.representation(using: .png, properties: [:])!
}
for s in [16, 32, 128, 256, 512] {
  for k in [1, 2] {
    let name = "icon_\(s)x\(s)" + (k == 2 ? "@2x" : "") + ".png"
    try render(s * k).write(to: dir.appendingPathComponent(name))
  }
}
