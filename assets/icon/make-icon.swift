// Draws the app icon: a menu bar strip with one pill covered by a black capsule, on a calm, opaque rounded square.
// Writes icon.png (1024 px) and icon.svg next to this file from the same geometry.
// Run: swift assets/icon/make-icon.swift   (build.sh turns icon.png into AppIcon.icns)
import AppKit

let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let size: CGFloat = 1024
let body = CGRect(x: 100, y: 100, width: 824, height: 824)  // macOS rounded-square grid: 824 on 1024
let bar = CGRect(x: 100, y: 924 - 236, width: 824, height: 236)  // menu bar strip across the top of the body
let pill = CGRect(x: 512 - 200, y: bar.midY - 74, width: 400, height: 148)
let bgTop = "#C9D8EA", bgBottom = "#8FA8C6", barColor = "#F4F7FB", pillTop = "#2B2D31", pillBottom = "#050506"

// Superellipse (n = 5) is close to Apple's continuous-corner shape.
func squirclePoints(_ r: CGRect, n: Double = 5, steps: Int = 720) -> [CGPoint] {
  (0..<steps).map { i in
    let t = Double(i) / Double(steps) * 2 * .pi
    let c = cos(t), s = sin(t)
    let x = pow(abs(c), 2 / n) * (c < 0 ? -1 : 1), y = pow(abs(s), 2 / n) * (s < 0 ? -1 : 1)
    return CGPoint(x: r.midX + x * r.width / 2, y: r.midY + y * r.height / 2)
  }
}

func color(_ hex: String) -> NSColor {
  let v = Int(hex.dropFirst(), radix: 16)!
  return NSColor(srgbRed: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
}

// PNG (Core Graphics, origin bottom-left)
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let shape = NSBezierPath(); let pts = squirclePoints(body)
shape.move(to: pts[0]); pts.dropFirst().forEach { shape.line(to: $0) }; shape.close()
NSGradient(starting: color(bgBottom), ending: color(bgTop))!.draw(in: shape, angle: 90)
NSGraphicsContext.saveGraphicsState(); shape.addClip(); color(barColor).setFill(); bar.fill(); NSGraphicsContext.restoreGraphicsState()
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow(); shadow.shadowOffset = NSSize(width: 0, height: -10); shadow.shadowBlurRadius = 28
shadow.shadowColor = NSColor.black.withAlphaComponent(0.22); shadow.set()
let capsule = NSBezierPath(roundedRect: pill, xRadius: pill.height / 2, yRadius: pill.height / 2)
color(pillBottom).setFill(); capsule.fill()
NSGraphicsContext.restoreGraphicsState()
NSGradient(starting: color(pillBottom), ending: color(pillTop))!.draw(in: capsule, angle: 90)
NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("icon.png"))

// SVG (origin top-left, so flip y)
let d = pts.enumerated().map { i, p in "\(i == 0 ? "M" : "L")\(String(format: "%.1f", p.x)) \(String(format: "%.1f", size - p.y))" }.joined(separator: " ") + " Z"
let svg = """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="\(bgTop)"/><stop offset="1" stop-color="\(bgBottom)"/></linearGradient>
    <linearGradient id="pill" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="\(pillTop)"/><stop offset="1" stop-color="\(pillBottom)"/></linearGradient>
    <clipPath id="body"><path d="\(d)"/></clipPath>
    <filter id="shadow" x="-20%" y="-40%" width="140%" height="180%"><feDropShadow dx="0" dy="10" stdDeviation="14" flood-color="#000" flood-opacity="0.22"/></filter>
  </defs>
  <path d="\(d)" fill="url(#bg)"/>
  <rect x="\(Int(bar.minX))" y="\(Int(size - bar.maxY))" width="\(Int(bar.width))" height="\(Int(bar.height))" fill="\(barColor)" clip-path="url(#body)"/>
  <rect x="\(Int(pill.minX))" y="\(Int(size - pill.maxY))" width="\(Int(pill.width))" height="\(Int(pill.height))" rx="\(Int(pill.height / 2))" fill="url(#pill)" filter="url(#shadow)"/>
</svg>

"""
try! svg.write(to: dir.appendingPathComponent("icon.svg"), atomically: true, encoding: .utf8)
print("wrote icon.png and icon.svg")
