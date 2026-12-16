import Cocoa
import ApplicationServices

// Covers selected macOS menu bar pills with a click-through capsule window.
// A target is an AXIdentifier prefix of an item in com.apple.MenuBarAgent's AXExtrasMenuBar,
// mapped to a style: "black" (solid cover) or "dim" (translucent black, YellowDot-like).
// Open the app (double-click, Spotlight, `open -a MenuBarPillCover`) to change them in the Settings window,
// or from Terminal (applied live, no restart):
//   defaults write io.github.hanmillee.menubar-pill-cover targets -dict "<prefix>" black "<prefix>" dim
//   defaults write io.github.hanmillee.menubar-pill-cover dimOpacity -float 0.6
// Run with --list to print the identifiers macOS is showing right now.
let label = "io.github.hanmillee.menubar-pill-cover"
let micPill = "av-module-pill"  // orange microphone pill ("AV Controls")
let bluePill = "live-activity-pill-com.apple.accessibility.AXVisualSupportAgent"  // blue "System & App Protection Override" pill
let defaultTargets = [micPill: "black", bluePill: "black"]
let defaultDim = 0.6
let prefs = UserDefaults.standard
// Read on every use so changes from the Settings window or `defaults write` apply live.
var targets: [String: String] { prefs.dictionary(forKey: "targets") as? [String: String] ?? defaultTargets }
var dimOpacity: Double { prefs.object(forKey: "dimOpacity") as? Double ?? defaultDim }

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
    // launchd (login, KeepAlive) starts us quietly; opening the app by hand shows Settings.
    if ProcessInfo.processInfo.environment["XPC_SERVICE_NAME"] != label { showSettings() }
    DistributedNotificationCenter.default().addObserver(forName: showSettingsNote, object: nil, queue: .main) { _ in self.showSettings() }
  }

  // Opening the app again while it runs (Finder, Spotlight, `open -a`) lands here.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    showSettings(); return false
  }

  var settings: Settings?
  func showSettings() {
    if settings == nil { settings = Settings(onChange: { [weak self] in self?.tick() }) }
    settings?.show(menuBarItems())
  }

  // Where each covered pill sits on every display that shows a menu bar (Cocoa coords).
  func wanted(_ items: [Item]) -> [String: (rect: NSRect, style: String)] {
    let screens = NSScreen.screens
    guard let primary = screens.first else { return [:] }
    var out: [String: (NSRect, String)] = [:]
    for item in items where item.frame.width > 0 {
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
    let items = menuBarItems()
    let want = wanted(items)
    for (key, w) in wins where want[key] == nil { w.orderOut(nil) }
    for (key, (f, style)) in want {
      let w = wins[key] ?? makeWin(); wins[key] = w
      if w.frame != f { w.setFrame(f, display: true) }
      w.contentView?.layer?.cornerRadius = f.height / 2
      w.contentView?.layer?.backgroundColor = NSColor.black.withAlphaComponent(style == "dim" ? dimOpacity : 1).cgColor
      if !w.isVisible { w.orderFrontRegardless() }
    }
    if settings?.window.isVisible == true { settings?.refresh(items) }
  }
}

let ko = Locale.preferredLanguages.first?.hasPrefix("ko") == true
func L(_ en: String, _ k: String) -> String { ko ? k : en }

// macOS 27.3 renamed the Accessibility permission for regular apps; the same Privacy_Accessibility link opens it.
let paneName: String = {
  let v = ProcessInfo.processInfo.operatingSystemVersion
  return v.majorVersion > 27 || (v.majorVersion == 27 && v.minorVersion >= 3)
    ? L("System & App Protection Override", "시스템 및 앱 보호 기능 오버라이드") : L("Accessibility", "손쉬운 사용")
}()

let agentPlist = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(label).plist")

// The LaunchAgent install.sh loads. KeepAlive only on a crash, so Quit stays quit until the next login.
func writeLaunchAgent() throws {
  let plist: [String: Any] = [
    "Label": label, "ProgramArguments": [Bundle.main.executablePath ?? CommandLine.arguments[0]],
    "RunAtLoad": true, "KeepAlive": ["SuccessfulExit": false], "ProcessType": "Interactive",
  ]
  try FileManager.default.createDirectory(at: agentPlist.deletingLastPathComponent(), withIntermediateDirectories: true)
  try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0).write(to: agentPlist)
}

final class Settings: NSObject {
  let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
  let onChange: () -> Void
  let list = NSStackView(), slider = NSSlider(), percent = NSTextField(labelWithString: ""), permission = NSTextField(wrappingLabelWithString: "")
  let login = NSButton(checkboxWithTitle: L("Start at login", "로그인할 때 시작"), target: nil, action: nil)
  var rows: [(prefix: String, seg: NSSegmentedControl)] = []
  var items: [Item] = []  // last menu bar snapshot, for the Live Activity rows
  let styles = ["off", "dim", "black"]

  init(onChange: @escaping () -> Void) {
    self.onChange = onChange
    super.init()
    window.title = L("MenuBarPillCover Settings", "MenuBarPillCover 설정")
    window.isReleasedWhenClosed = false
    list.orientation = .vertical; list.alignment = .leading; list.spacing = 8
    slider.minValue = 0.1; slider.maxValue = 0.9; slider.target = self; slider.action = #selector(dimChanged)
    slider.widthAnchor.constraint(equalToConstant: 200).isActive = true
    percent.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
    login.target = self; login.action = #selector(loginChanged)
    permission.preferredMaxLayoutWidth = 300
    let open = NSButton(title: L("Open System Settings", "시스템 설정 열기"), target: self, action: #selector(openPane))
    let reset = NSButton(title: L("Reset to Defaults", "기본값으로 재설정"), target: self, action: #selector(resetDefaults))
    let quit = NSButton(title: L("Quit", "종료"), target: NSApp, action: #selector(NSApplication.terminate(_:)))
    let hint = NSTextField(wrappingLabelWithString: L("Other pills show up here while macOS displays them.",
                                                      "다른 알약은 macOS에 표시되는 동안 여기에 나타납니다."))
    hint.textColor = .secondaryLabelColor; hint.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    let header = NSTextField(labelWithString: L("Pills to cover", "가릴 알약"))
    header.font = .boldSystemFont(ofSize: NSFont.systemFontSize)
    func line(_ v: [NSView]) -> NSStackView { let s = NSStackView(views: v); s.spacing = 8; return s }
    let sep = NSBox(); sep.boxType = .separator
    let spacer = NSView(); spacer.setContentHuggingPriority(.init(1), for: .horizontal)
    let root = NSStackView(views: [
      header, list, hint, sep,
      line([NSTextField(labelWithString: L("Dim strength", "반투명 진하기")), slider, percent]),
      login, line([permission, open]), line([reset, spacer, quit]),
    ])
    root.orientation = .vertical; root.alignment = .leading; root.spacing = 12
    root.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
    root.setCustomSpacing(6, after: header); root.setCustomSpacing(6, after: list)
    for v in [list, sep, root.views.last!] { v.widthAnchor.constraint(equalTo: root.widthAnchor, constant: -40).isActive = true }
    window.contentView = root
  }

  func show(_ items: [Item]) {
    refresh(items)
    if !window.isVisible { window.center() }
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }

  // Known pills, any prefix set from Terminal, and Live Activity pills on screen right now.
  func refresh(_ items: [Item]? = nil) {
    if let items { self.items = items }
    let t = targets
    var want: [(String, String)] = [
      (micPill, L("Microphone and camera (orange pill)", "마이크와 카메라 (주황색 알약)")),
      (bluePill, L("System & App Protection Override (blue pill)", "시스템 및 앱 보호 기능 오버라이드 (파란색 알약)")),
    ]
    for p in t.keys.sorted() where !want.contains(where: { $0.0 == p }) { want.append((p, p)) }
    for i in self.items where i.subrole == "AXLiveActivity" && !want.contains(where: { i.id.hasPrefix($0.0) }) {
      want.append((i.id, i.desc.isEmpty ? i.id : i.desc))
    }
    if want.map(\.0) != rows.map(\.prefix) {
      list.arrangedSubviews.forEach { $0.removeFromSuperview() }
      rows = want.map { p, name in
        let seg = NSSegmentedControl(labels: [L("Off", "끔"), L("Dim", "반투명"), L("Black", "검은색")],
                                     trackingMode: .selectOne, target: self, action: #selector(styleChanged))
        let text = NSTextField(labelWithString: name); text.toolTip = p
        text.lineBreakMode = .byTruncatingMiddle
        text.setContentHuggingPriority(.init(1), for: .horizontal)
        text.setContentCompressionResistancePriority(.init(249), for: .horizontal)
        text.widthAnchor.constraint(greaterThanOrEqualToConstant: 290).isActive = true
        let row = NSStackView(views: [text, seg])
        list.addArrangedSubview(row)
        row.widthAnchor.constraint(equalTo: list.widthAnchor).isActive = true
        return (p, seg)
      }
    }
    for r in rows { r.seg.selectedSegment = styles.firstIndex(of: t[r.prefix] ?? "off") ?? 0 }
    slider.doubleValue = dimOpacity
    percent.stringValue = "\(Int((dimOpacity * 100).rounded()))%"
    login.state = FileManager.default.fileExists(atPath: agentPlist.path) ? .on : .off
    permission.stringValue = AXIsProcessTrusted()
      ? L("Menu bar access is allowed.", "메뉴 막대 접근 권한이 허용되어 있습니다.")
      : L("Not allowed yet. Turn on MenuBarPillCover in Privacy & Security > \(paneName).",
          "아직 허용되지 않았습니다. 개인정보 보호 및 보안 > \(paneName)에서 MenuBarPillCover를 켜세요.")
    window.setContentSize(window.contentView!.fittingSize)
  }

  @objc func styleChanged(_ seg: NSSegmentedControl) {
    guard let r = rows.first(where: { $0.seg === seg }) else { return }
    var t = targets
    t[r.prefix] = seg.selectedSegment == 0 ? nil : styles[seg.selectedSegment]
    prefs.set(t, forKey: "targets"); onChange()
  }

  @objc func dimChanged() {
    prefs.set((slider.doubleValue * 100).rounded() / 100, forKey: "dimOpacity")
    percent.stringValue = "\(Int((dimOpacity * 100).rounded()))%"; onChange()
  }

  @objc func loginChanged() {
    // ponytail: only writes/removes the plist; launchd picks it up at the next login (bootstrapping now would start a second copy).
    do { if login.state == .on { try writeLaunchAgent() } else { try FileManager.default.removeItem(at: agentPlist) } }
    catch { NSAlert(error: error).runModal() }
    refresh()
  }

  @objc func openPane() {
    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
  }

  @objc func resetDefaults() {
    prefs.removeObject(forKey: "targets"); prefs.removeObject(forKey: "dimOpacity")
    onChange(); refresh()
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

if CommandLine.arguments.contains("--write-launch-agent") {  // used by install.sh
  do { try writeLaunchAgent(); exit(0) } catch { print(error); exit(1) }
}

// One copy only. LaunchServices does not always route a reopen to the copy launchd started,
// so a second copy asks the running one to show Settings and exits (exit 0, so launchd leaves it be).
let showSettingsNote = Notification.Name("\(label).showSettings")
if let other = NSRunningApplication.runningApplications(withBundleIdentifier: label).first(where: { $0 != .current }) {
  if #available(macOS 14, *) { NSApplication.shared.yieldActivation(to: other) }
  DistributedNotificationCenter.default().postNotificationName(showSettingsNote, object: nil, userInfo: nil, deliverImmediately: true)
  exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let d = Cover(); app.delegate = d
// No menu is shown for an accessory app, but its key equivalents still work in the Settings window.
let appMenu = NSMenu()
appMenu.addItem(withTitle: L("Close", "닫기"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
appMenu.addItem(withTitle: L("Quit", "종료"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
app.mainMenu = NSMenu(); app.mainMenu?.addItem(NSMenuItem()); app.mainMenu?.items[0].submenu = appMenu
app.run()
