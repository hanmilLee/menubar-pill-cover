import Cocoa
import ApplicationServices

// Covers selected macOS menu bar pills with a click-through capsule window.
// A target is an AXIdentifier prefix of an item in com.apple.MenuBarAgent's AXExtrasMenuBar,
// mapped to a style: "black" (solid cover) or "dim" (translucent black, YellowDot-like).
// Override with:
//   defaults write io.github.hanmillee.menubar-pill-cover targets -dict "<prefix>" black "<prefix>" dim
//   defaults write io.github.hanmillee.menubar-pill-cover dimOpacity -float 0.6
// Run with --list to print the identifiers macOS is showing right now.
let defaultTargets = [
  "av-module-pill": "black",  // orange microphone pill ("AV Controls")
  "live-activity-pill-com.apple.accessibility.AXVisualSupportAgent": "black",  // blue "System & App Protection Override" pill
]
let prefs = UserDefaults.standard
let targets = prefs.dictionary(forKey: "targets") as? [String: String] ?? defaultTargets
let dimOpacity = prefs.object(forKey: "dimOpacity") as? Double ?? 0.6

struct Item { let id, desc, subrole: String; let frame: CGRect }  // frame: AX global coords, origin top-left

func attr(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
  var v: CFTypeRef?
  return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}

func menuBarItems() -> [Item] {
  var out: [Item] = []
  for app in NSWorkspace.shared.runningApplications where app.bundleIdentifier == "com.apple.MenuBarAgent" {
    guard let bar = attr(AXUIElementCreateApplication(app.processIdentifier), "AXExtrasMenuBar") else { continue }
    for k in attr(bar as! AXUIElement, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
      var pt = CGPoint.zero, sz = CGSize.zero
      if let p = attr(k, kAXPositionAttribute) { AXValueGetValue(p as! AXValue, .cgPoint, &pt) }
      if let z = attr(k, kAXSizeAttribute) { AXValueGetValue(z as! AXValue, .cgSize, &sz) }
      out.append(Item(id: attr(k, "AXIdentifier") as? String ?? "", desc: attr(k, kAXDescriptionAttribute) as? String ?? "",
                      subrole: attr(k, kAXSubroleAttribute) as? String ?? "", frame: CGRect(origin: pt, size: sz)))
    }
  }
  return out
}

// Longest matching prefix wins.
func target(for id: String) -> (prefix: String, style: String)? {
  targets.filter { id.hasPrefix($0.key) }.max { $0.key.count < $1.key.count }.map { ($0.key, $0.value) }
}

func menuBarHeight(_ s: NSScreen) -> CGFloat { s.frame.maxY - s.visibleFrame.maxY }

func displayID(_ s: NSScreen) -> UInt32 { (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0 }

final class Cover: NSObject, NSApplicationDelegate {
  var wins: [String: NSPanel] = [:]  // key: "<prefix>#<displayID>"
  var timer: Timer?

  func makeWin() -> NSPanel {
    let w = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    w.isOpaque = false; w.backgroundColor = .clear; w.hasShadow = false
    w.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
    w.ignoresMouseEvents = true
    w.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
    let v = NSView(); v.wantsLayer = true
    w.contentView = v
    return w
  }

  func applicationDidFinishLaunching(_ n: Notification) {
    let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
    if !AXIsProcessTrustedWithOptions(opts) { NSLog("MenuBarPillCover: accessibility not granted yet") }
    timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in self.tick() }
    NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { _ in self.tick() }
    tick()
  }

  // Where each covered pill sits on every display that shows a menu bar (Cocoa coords).
  func wanted() -> [String: (rect: NSRect, style: String)] {
    let screens = NSScreen.screens
    guard let primary = screens.first else { return [:] }
    var out: [String: (NSRect, String)] = [:]
    for item in menuBarItems() where item.frame.width > 0 {
      guard let t = target(for: item.id) else { continue }
      let r = NSRect(x: item.frame.minX, y: primary.frame.height - item.frame.maxY, width: item.frame.width, height: item.frame.height)
      guard let home = screens.first(where: { $0.frame.contains(NSPoint(x: r.midX, y: r.midY)) }) else { continue }
      // AX only reports the pill on one menu bar. With "Displays have separate Spaces" every display has its own
      // menu bar with the same items, so mirror the pill at the same distance from each display's right edge.
      // ponytail: assumes identical right-edge layout on every display; per-screen AX positions would be exact if macOS ever exposes them.
      for s in NSScreen.screensHaveSeparateSpaces ? screens : [home] {
        var f = r
        if s != home {
          let bar = menuBarHeight(s) > 0 ? menuBarHeight(s) : menuBarHeight(home)
          f.size.height = min(r.height, bar)
          f.origin.x = s.frame.maxX - (home.frame.maxX - r.minX)
          f.origin.y = s.frame.maxY - (bar - f.height) / 2 - f.height
        }
        out["\(t.prefix)#\(displayID(s))"] = (f, t.style)
      }
    }
    return out
  }

  func tick() {
    let want = wanted()
    for (key, w) in wins where want[key] == nil { w.orderOut(nil) }
    for (key, (f, style)) in want {
      let w = wins[key] ?? makeWin(); wins[key] = w
      if w.frame != f { w.setFrame(f, display: true) }
      w.contentView?.layer?.cornerRadius = f.height / 2
      w.contentView?.layer?.backgroundColor = NSColor.black.withAlphaComponent(style == "dim" ? dimOpacity : 1).cgColor
      if !w.isVisible { w.orderFrontRegardless() }
    }
  }
}

if CommandLine.arguments.contains("--list") {
  guard AXIsProcessTrusted() else {
    print("Accessibility is not granted to the process running this command (for a terminal, grant it to the terminal app).")
    exit(1)
  }
  for i in menuBarItems() where !i.id.isEmpty {
    print("\(i.id)\t\(i.desc)\t\(i.subrole)\t\(target(for: i.id)?.style ?? "-")")
  }
  exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let d = Cover(); app.delegate = d
app.run()
