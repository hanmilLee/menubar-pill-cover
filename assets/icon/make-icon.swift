// Draws the app icon: a black capsule sliding shut over an orange pill, with one orange sliver still showing, on a light rounded square.
// Writes icon.png (1024 px) and icon.svg next to this file from the same geometry.
// Run: swift assets/icon/make-icon.swift   (build.sh turns icon.png into AppIcon.icns)
import AppKit

let dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let size: CGFloat = 1024
// Geometry in SVG coordinates (origin top-left); the PNG side flips y.
let body = CGRect(x: 100, y: 100, width: 824, height: 824)  // macOS rounded-square grid: 824 on 1024
let pill = CGRect(x: 262, y: 392, width: 600, height: 240)  // the orange indicator
let cover = CGRect(x: 162, y: 392, width: 600, height: 240)  // the black capsule, 100 px short of covering it
let shine = CGRect(x: cover.minX + 42, y: cover.minY + 6, width: cover.width - 84, height: cover.height * 0.42)
let bgTop = "#FBFBFC", bgBottom = "#E1E4E9", orangeTop = "#FFB547", orangeBottom = "#FF8A00", coverTop = "#34363C", coverBottom = "#050506"

// Superellipse (n = 5) is close to Apple's continuous-corner shape.
func squirclePoints(_ r: CGRect, n: Double = 5, steps: Int = 240) -> [CGPoint] {
  (0..<steps).map { i in
    let t = Double(i) / Double(steps) * 2 * .pi
    let c = cos(t), s = sin(t)
    let x = pow(abs(c), 2 / n) * (c < 0 ? -1 : 1), y = pow(abs(s), 2 / n) * (s < 0 ? -1 : 1)
    return CGPoint(x: r.midX + x * r.width / 2, y: r.midY + y * r.height / 2)
  }
}

func color(_ hex: String, _ alpha: CGFloat = 1) -> NSColor {
  let v = Int(hex.dropFirst(), radix: 16)!
  return NSColor(srgbRed: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: alpha)
}

// PNG (Core Graphics, origin bottom-left)
func flip(_ r: CGRect) -> CGRect { CGRect(x: r.minX, y: size - r.maxY, width: r.width, height: r.height) }
func capsulePath(_ r: CGRect) -> NSBezierPath { NSBezierPath(roundedRect: flip(r), xRadius: r.height / 2, yRadius: r.height / 2) }
func withShadow(dy: CGFloat, blur: CGFloat, alpha: CGFloat, _ draw: () -> Void) {
  NSGraphicsContext.saveGraphicsState()
  let s = NSShadow(); s.shadowOffset = NSSize(width: 0, height: -dy); s.shadowBlurRadius = blur
  s.shadowColor = NSColor.black.withAlphaComponent(alpha); s.set(); draw()
  NSGraphicsContext.restoreGraphicsState()
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let pts = squirclePoints(flip(body))
let shape = NSBezierPath(); shape.move(to: pts[0]); pts.dropFirst().forEach { shape.line(to: $0) }; shape.close()
withShadow(dy: 12, blur: 28, alpha: 0.30) { color(bgBottom).setFill(); shape.fill() }
NSGradient(starting: color(bgBottom), ending: color(bgTop))!.draw(in: shape, angle: 90)
NSGraphicsContext.saveGraphicsState(); shape.addClip()
NSGradient(starting: color(orangeBottom), ending: color(orangeTop))!.draw(in: capsulePath(pill), angle: 90)
withShadow(dy: 14, blur: 36, alpha: 0.28) { color(coverBottom).setFill(); capsulePath(cover).fill() }
NSGradient(starting: color(coverBottom), ending: color(coverTop))!.draw(in: capsulePath(cover), angle: 90)
color("#FFFFFF", 0.10).setFill(); capsulePath(shine).fill()
NSGraphicsContext.restoreGraphicsState()
// Thin light rim on the upper half keeps the edge visible on white pages.
let rim = NSBezierPath(cgPath: shape.cgPath.copy(strokingWithWidth: 3, lineCap: .butt, lineJoin: .round, miterLimit: 10))
NSGradient(colors: [color("#FFFFFF", 0), color("#FFFFFF", 0), color("#FFFFFF", 0.55)], atLocations: [0, 0.5, 1],
           colorSpace: .sRGB)!.draw(in: rim, angle: 90)
NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("icon.png"))

// SVG (origin top-left)
let d = squirclePoints(body).enumerated().map { i, p in "\(i == 0 ? "M" : "L")\(String(format: "%.1f", p.x)) \(String(format: "%.1f", p.y))" }.joined(separator: " ") + " Z"
func rect(_ r: CGRect, _ attrs: String) -> String {
  "<rect x=\"\(r.minX)\" y=\"\(r.minY)\" width=\"\(r.width)\" height=\"\(r.height)\" rx=\"\(r.height / 2)\" \(attrs)/>"
}
let svg = """
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="\(bgTop)"/><stop offset="1" stop-color="\(bgBottom)"/></linearGradient>
    <linearGradient id="or" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="\(orangeTop)"/><stop offset="1" stop-color="\(orangeBottom)"/></linearGradient>
    <linearGradient id="bk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="\(coverTop)"/><stop offset="1" stop-color="\(coverBottom)"/></linearGradient>
    <linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0.55"/><stop offset="0.5" stop-color="#fff" stop-opacity="0"/></linearGradient>
    <clipPath id="body"><path d="\(d)"/></clipPath>
    <filter id="bs" x="-10%" y="-10%" width="120%" height="125%"><feDropShadow dx="0" dy="12" stdDeviation="14" flood-color="#000" flood-opacity="0.30"/></filter>
    <filter id="sh" x="-30%" y="-50%" width="160%" height="200%"><feDropShadow dx="0" dy="14" stdDeviation="18" flood-color="#000" flood-opacity="0.28"/></filter>
  </defs>
  <path d="\(d)" fill="url(#bg)" filter="url(#bs)"/>
  <g clip-path="url(#body)">
    \(rect(pill, "fill=\"url(#or)\""))
    \(rect(cover, "fill=\"url(#bk)\" filter=\"url(#sh)\""))
    \(rect(shine, "fill=\"#fff\" opacity=\"0.10\""))
  </g>
  <path d="\(d)" fill="none" stroke="url(#rim)" stroke-width="3"/>
</svg>

"""
try! svg.write(to: dir.appendingPathComponent("icon.svg"), atomically: true, encoding: .utf8)
print("wrote icon.png and icon.svg")
