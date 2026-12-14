import AppKit
import Foundation
import UniformTypeIdentifiers

private func uptime() -> Double { ProcessInfo.processInfo.systemUptime }

final class SpriteView: NSView {
  var petID: String?
  var artwork: Artwork?
  var pose = Pose(row: .idle, col: 0)
  private(set) var painted: Pose?
  private(set) var frames = 0
  private var grab: NSPoint?
  private var anchor: NSPoint?
  var playback = Playback(at: 0)
  var menuBuilder: (() -> NSMenu)?
  var savePosition: (() -> Void)?
  var isDragging: Bool { grab != nil }
  override var isOpaque: Bool { false }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.setFill()
    bounds.fill(using: .copy)
    guard let artwork else { return }
    NSGraphicsContext.current?.imageInterpolation = .high
    artwork.cells[pose.row.rawValue][pose.col].draw(
      in: bounds, from: .zero, operation: .sourceOver, fraction: 1)
    if painted != pose {
      painted = pose
      frames += 1
    }
  }
  override func mouseDown(with event: NSEvent) {
    if event.clickCount == 2 {
      playback.trigger(.jump, at: uptime())
      return
    }
    grab = event.locationInWindow
    anchor = NSEvent.mouseLocation
  }
  override func mouseDragged(with event: NSEvent) {
    guard let grab, let anchor else { return }
    let point = NSEvent.mouseLocation
    let dx = point.x - anchor.x
    let dy = point.y - anchor.y
    if hypot(dx, dy) >= 3 {
      playback.dragIndex = heading(x: dx, y: dy, divisions: 8, previous: playback.dragIndex)
      self.anchor = point
    }
    window?.setFrameOrigin(NSPoint(x: point.x - grab.x, y: point.y - grab.y))
  }
  override func mouseUp(with event: NSEvent) { finishDrag() }
  func finishDrag() {
    guard grab != nil else { return }
    grab = nil
    anchor = nil
    playback.dragIndex = nil
    savePosition?()
  }
  override func rightMouseDown(with event: NSEvent) {
    if let menu = menuBuilder?() { NSMenu.popUpContextMenu(menu, with: event, for: self) }
  }
}

// Only explicit validation launches record counters. Ordinary launches write no timeline.
final class Probe {
  private var handle: FileHandle?
  private var origin: Double?
  private var next = 0.0
  private var duration = 90.0
  private(set) var observerTurn: String?
  private(set) var wakeCheck = false
  private var finishMarker: URL?
  private(set) var monitoring = false
  var observing: Bool { monitoring && handle != nil }
  init() {
    let args = CommandLine.arguments
    guard args.count == 3, ["--verify", "--monitor", "--wake-check"].contains(args[1]),
      args[2].hasPrefix("RemMini."),
      args[2].dropFirst(8).allSatisfy({ $0.isLetter || $0.isNumber }), args[2].count == 16
    else { return }
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(args[2])
    wakeCheck = args[1] == "--wake-check"
    if args[1] == "--monitor" || wakeCheck {
      monitoring = true
      duration = wakeCheck ? 720 : 600
      if wakeCheck { finishMarker = dir.appendingPathComponent("finish") }
      let marker = dir.appendingPathComponent("observer.turn")
      if let s = try? String(contentsOf: marker, encoding: .utf8).trimmingCharacters(
        in: .whitespacesAndNewlines),
        UUID(uuidString: s) != nil
      {
        observerTurn = s
        try? FileManager.default.removeItem(at: marker)
      }
    }
    let file = dir.appendingPathComponent("health.jsonl")
    if FileManager.default.createFile(
      atPath: file.path, contents: Data(), attributes: [.posixPermissions: 0o600])
    {
      handle = try? FileHandle(forWritingTo: file)
    }
  }
  func sample(
    _ now: Double, view: SpriteView, activity: Activity, errors: Int, linked: Bool, bundled: Bool
  ) {
    guard let handle, let pose = view.painted else { return }
    if origin == nil {
      origin = now
      next = now
    }
    guard now >= next, let origin else { return }
    let window = view.window
    let ordered = window?.isVisible == true && window?.screen != nil
    let visible = ordered && window?.occlusionState.contains(.visible) == true
    let record: [String: Any] = [
      "age": now - origin, "at": Date().timeIntervalSince1970,
      "pid": ProcessInfo.processInfo.processIdentifier, "ordered": ordered,
      "visible": visible, "ok": activity.ok,
      "errors": errors, "tasks": activity.running, "requested": activity.motion.rawValue,
      "readAt": activity.sampledAt, "observerSkipped": activity.observerSkipped,
      "target": view.pose.row.rawValue, "frame": view.pose.col,
      "reduced": NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
      "manual": view.playback.isManual, "drag": view.isDragging, "napAfter": view.playback.napDelay,
      "linked": linked, "demo": view.playback.playingDemo,
      "hasActivities": view.artwork?.hasActivities == true,
      "bundled": bundled,
      "pet": view.petID ?? (bundled ? "sprout-mini" : "local"),
      "row": pose.row.rawValue, "column": pose.col, "draws": view.frames,
    ]
    if let data = try? JSONSerialization.data(withJSONObject: record, options: [.sortedKeys]) {
      try? handle.write(contentsOf: data + Data([10]))
    }
    next = now + 0.18
    if now - origin >= duration
      || finishMarker.map({ FileManager.default.fileExists(atPath: $0.path) }) == true
    {
      try? handle.close()
      self.handle = nil
    }
  }
}

final class Controller: NSObject, NSApplicationDelegate {
  let sprite = SpriteView()
  lazy var reader = TaskReader(
    ignoringTurn: probe.observerTurn, includeObserverTools: probe.wakeCheck)
  private let ordinaryReader = TaskReader()
  let worker = DispatchQueue(label: "local.remmini.status", qos: .utility)
  let prefs = UserDefaults.standard
  let probe = Probe()
  var panel: NSPanel!
  var activity = Activity()
  var reading = false
  var nextRead = 0.0
  var errors = 0, failures = 0
  var timer: Timer?
  var width: CGFloat = 96
  private var custom = false
  private var tracking: Bool { prefs.bool(forKey: "followCodex") || probe.observing }
  private var previousTracking = false
  private var generation = 0
  private var missingPack = false
  private let library = PetLibrary()
  private var downloading = false
  private func loadPack(_ url: URL?, id: String? = nil) throws {
    let artwork = try url.map { try Artwork(source: $0) } ?? Artwork()
    if id != nil && !artwork.hasActivities { throw ArtworkError("Incomplete V3 pet") }
    try library.select(id)
    sprite.petID = id
    sprite.artwork = artwork
    sprite.needsDisplay = true
    custom = url != nil
    missingPack = false
    if id != nil || url == nil { prefs.removeObject(forKey: "artworkPath") }
  }
  private func selectInstalled(_ id: String) throws {
    try loadPack(library.folder(id), id: id)
  }
  @objc private func selectItem(_ item: NSMenuItem) {
    guard let id = item.representedObject as? String else { return }
    do { try selectInstalled(id) } catch { NSAlert(error: error).runModal() }
  }
  func application(_ application: NSApplication, open urls: [URL]) {
    guard urls.count == 1, let id = PetLibrary.requested(urls[0]), !downloading else { return }
    Task { @MainActor in
      guard !downloading else { return }
      downloading = true
      defer { downloading = false }
      let alert = NSAlert()
      alert.messageText = ui("安装并切换宠物？", "Install and switch pet?")
      alert.informativeText = id + "\nhttps://hjingsuper.github.io/remmini/"
      alert.addButton(withTitle: ui("安装", "Install"))
      alert.addButton(withTitle: ui("取消", "Cancel"))
      NSApp.activate()
      guard alert.runModal() == .alertFirstButtonReturn else { return }
      do {
        let url = try await library.download(id)
        try loadPack(url, id: id)
      } catch { NSAlert(error: error).runModal() }
    }
  }
  private func choosePack() {
    let open = NSOpenPanel()
    open.title = ui("选择 V3 图集或素材目录", "Choose a V3 sheet or artwork folder")
    open.canChooseFiles = true
    open.canChooseDirectories = true
    open.allowedContentTypes = [.webP, .png, .applicationBundle, .folder]
    open.allowsMultipleSelection = false
    NSApp.activate()
    guard open.runModal() == .OK, let url = open.url else { return }
    do {
      try loadPack(url)
      prefs.set(url.path, forKey: "artworkPath")
    } catch {
      let alert = NSAlert()
      alert.messageText = ui(
        "无法导入图集，已保留当前角色", "Couldn't import artwork. Your current pet is unchanged.")
      alert.informativeText = error.localizedDescription
      alert.runModal()
    }
  }
  func applicationDidFinishLaunching(_ notification: Notification) {
    let others = NSRunningApplication.runningApplications(
      withBundleIdentifier: Bundle.main.bundleIdentifier ?? "local.remmini.taskplayer"
    ).filter {
      $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated
    }
    if !others.isEmpty {
      NSApp.terminate(nil)
      return
    }
    prefs.register(defaults: [
      "width": 96, "follow": true, "hover": true, "nap": 180, "followCodex": true,
    ])
    do {
      if let id = library.selected {
        try selectInstalled(id)
      } else if let path = prefs.string(forKey: "artworkPath") {
        try loadPack(URL(fileURLWithPath: path))
      } else {
        try loadPack(nil)
      }
    } catch {
      sprite.artwork = Artwork()
      missingPack = true
    }
    let size = prefs.integer(forKey: "width")
    if [80, 96, 128, 160].contains(size) { width = CGFloat(size) }
    guard let screen = NSScreen.main?.visibleFrame else {
      NSApp.terminate(nil)
      return
    }
    let h = width * 208 / 192
    var pos = NSRect(x: screen.maxX - width - 18, y: screen.maxY - h - 28, width: width, height: h)
    if prefs.object(forKey: "x") != nil {
      pos.origin = NSPoint(x: prefs.double(forKey: "x"), y: prefs.double(forKey: "y"))
    }
    panel = NSPanel(
      contentRect: pos, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    panel.title = "RemMini"
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.hidesOnDeactivate = false
    panel.level = .floating
    panel.collectionBehavior = [
      .canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle,
    ]
    panel.isReleasedWhenClosed = false
    panel.contentView = sprite
    sprite.menuBuilder = { [weak self] in self?.menu() ?? NSMenu() }
    sprite.savePosition = { [weak self] in self?.position() }
    sprite.toolTip = ui(
      "拖动移动，双击跳跃，右键查看动作和设置",
      "Drag to move, double-click to jump, right-click for actions and settings")
    sprite.playback = Playback(at: uptime())
    preferences()
    position()
    panel.orderFrontRegardless()
    let t = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.step() }
    t.tolerance = 0.004
    timer = t
    RunLoop.main.add(t, forMode: .common)
    step()
  }
  func preferences() {
    sprite.playback.follow = prefs.bool(forKey: "follow")
    sprite.playback.hover = prefs.bool(forKey: "hover")
    sprite.playback.napDelay = prefs.double(forKey: "nap")
  }
  func position() {
    guard let panel, let screen = panel.screen ?? NSScreen.main else { return }
    let guide = screen.visibleFrame
    let f = panel.frame
    let pos = NSPoint(
      x: max(guide.minX, min(guide.maxX - f.width, f.minX)),
      y: max(guide.minY, min(guide.maxY - f.height, f.minY)))
    panel.setFrameOrigin(pos)
    prefs.set(pos.x, forKey: "x")
    prefs.set(pos.y, forKey: "y")
  }
  func applicationDidChangeScreenParameters(_ notification: Notification) { position() }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    if let id = library.selected, id != sprite.petID {
      do { try selectInstalled(id) } catch { NSAlert(error: error).runModal() }
    }
    position()
    panel?.orderFrontRegardless()
    return true
  }
  func menu() -> NSMenu {
    let menu = NSMenu()
    func entry(_ m: NSMenu, _ title: String, _ tag: Int, _ checked: Bool = false) {
      let item = m.addItem(withTitle: title, action: #selector(performItem(_:)), keyEquivalent: "")
      item.tag = tag
      item.target = self
      item.state = checked ? .on : .off
    }
    func group(_ title: String) -> NSMenu {
      let m = NSMenu(title: title)
      menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = m
      return m
    }
    let current =
      tracking && !activity.ok
      ? ui("等待本地任务数据", "Waiting for local task data") : sprite.pose.row.label
    menu.addItem(withTitle: "RemMini · " + current, action: nil, keyEquivalent: "").isEnabled =
      false
    if missingPack || sprite.artwork?.hasActivities == false {
      let hint =
        missingPack
        ? ui("图集不可用，已切回内置角色", "Artwork unavailable. Using the bundled pet.")
        : ui("仅主图集，工作时显示思考", "Base sheet only. Tasks use Thinking.")
      menu.addItem(withTitle: hint, action: nil, keyEquivalent: "").isEnabled = false
    }
    entry(menu, sprite.playback.playingDemo ? ui("停止演示", "Stop demo") : ui("播放演示", "Play demo"), 52)
    entry(menu, ui("跟随 Codex 任务", "Follow Codex tasks"), 53, tracking)
    menu.items.last?.isEnabled = !probe.observing
    entry(menu, ui("导入本地图集…", "Import local artwork…"), 54)
    let libraryMenu = group(ui("切换宠物", "Switch pet"))
    entry(libraryMenu, ui("内置小芽", "Built-in Sprout"), 55, !custom)
    for id in library.installed {
      let item = libraryMenu.addItem(
        withTitle: id, action: #selector(selectItem(_:)), keyEquivalent: "")
      item.target = self
      item.representedObject = id
      item.state = id == sprite.petID ? .on : .off
    }
    entry(libraryMenu, ui("打开宠物图鉴…", "Open pet gallery…"), 56)
    menu.addItem(.separator())
    entry(menu, Motion.wave.label, Motion.wave.rawValue)
    entry(menu, Motion.jump.label, Motion.jump.rawValue)
    let demo = group(ui("预览动作", "Preview action"))
    for action in [
      Motion.reading, .coding, .searching, .thinking, .waiting, .review, .failed, .nap,
    ] {
      entry(demo, action.label, action.rawValue)
    }
    demo.addItem(.separator())
    for action in Motion.directions { entry(demo, action.label, action.rawValue) }
    menu.addItem(.separator())
    entry(menu, ui("视线跟随鼠标", "Follow pointer"), 50, sprite.playback.follow)
    entry(menu, ui("悬停挥手", "Wave on hover"), 51, sprite.playback.hover)
    let nap = group(ui("空闲打盹", "Nap after"))
    for i in [60, 180, 300, 600, 0] {
      entry(
        nap, i == 0 ? ui("关闭", "Off") : "\(i/60) " + ui("分钟", "min"), 1000 + i,
        Double(i) == sprite.playback.napDelay)
    }
    let sizes = group(ui("显示大小", "Size"))
    for i in [80, 96, 128, 160] { entry(sizes, "\(i) pt", i, Int(width) == i) }
    menu.addItem(.separator())
    entry(menu, ui("退出 RemMini", "Quit RemMini"), -1)
    return menu
  }
  @objc func performItem(_ item: NSMenuItem) {
    let n = item.tag
    switch n {
    case -1: NSApp.terminate(nil)
    case 52: sprite.playback.demo(at: uptime())
    case 53:
      if !probe.observing { prefs.set(!tracking, forKey: "followCodex") }
    case 54: choosePack()
    case 55:
      do { try loadPack(nil) } catch { NSAlert(error: error).runModal() }
    case 56:
      NSWorkspace.shared.open(URL(string: "https://hjingsuper.github.io/remmini/")!)
    case 50:
      prefs.set(!sprite.playback.follow, forKey: "follow")
      preferences()
    case 51:
      prefs.set(!sprite.playback.hover, forKey: "hover")
      preferences()
    case 1000...1600:
      prefs.set(n - 1000, forKey: "nap")
      preferences()
    case 80, 96, 128, 160:
      let old = panel.frame
      let w = CGFloat(n)
      let h = w * 208 / 192
      width = w
      prefs.set(n, forKey: "width")
      panel.setFrame(NSRect(x: old.maxX - w, y: old.maxY - h, width: w, height: h), display: true)
      position()
    default:
      if let action = Motion(rawValue: n), !action.isGaze {
        sprite.playback.trigger(action, at: uptime(), preview: action != .wave && action != .jump)
      }
    }
  }
  func step() {
    let t = uptime()
    let linked = tracking
    if linked != previousTracking {
      generation += 1
      previousTracking = linked
      activity = Activity()
      nextRead = 0
      failures = 0
      if !linked {
        worker.async { [reader, ordinaryReader] in
          reader.disconnect()
          ordinaryReader.disconnect()
        }
      }
    }
    if linked && !reading && t >= nextRead {
      reading = true
      let request = generation
      nextRead = t + (activity.running > 0 ? 0.55 : 0.85)
      let source = probe.observing ? reader : ordinaryReader
      worker.async { [weak self] in
        guard let self else { return }
        let a = source.sample()
        DispatchQueue.main.async {
          self.reading = false
          guard self.generation == request else { return }
          if a.ok {
            self.failures = 0
            self.activity = a
          } else {
            self.errors += 1
            self.failures += 1
            if self.failures > 3 { self.activity = Activity() }
          }
        }
      }
    }
    let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    let dragging = sprite.isDragging
    sprite.playback.pointer(NSEvent.mouseLocation, in: panel.frame, now: t, dragging: dragging)
    let pose = sprite.playback.pose(now: t, task: activity.motion, reduced: reduced)
    if pose != sprite.pose || sprite.painted == nil {
      sprite.pose = pose
      sprite.needsDisplay = true
    }
    probe.sample(
      t, view: sprite, activity: activity, errors: errors, linked: linked, bundled: !custom)
  }
}
// The installer invokes this before opening the app. No window or task reader is started.
if CommandLine.arguments.dropFirst().first == "--install-pack" {
  let args = CommandLine.arguments
  do {
    guard args.count == 5, let home = ProcessInfo.processInfo.environment["HOME"],
      home.hasPrefix("/"), home != "/"
    else { throw ArtworkError("Expected pet ID, archive and checksum") }
    let lib = PetLibrary(home: URL(fileURLWithPath: home))
    let zip = try Data(contentsOf: URL(fileURLWithPath: args[3]), options: .mappedIfSafe)
    let installed = try lib.install(args[2], zip: zip, sha: args[4])
    print("Selected V3 · " + installed.lastPathComponent)
    exit(0)
  } catch {
    fputs(error.localizedDescription + "\n", stderr)
    exit(1)
  }
}
let app = NSApplication.shared
let controller = Controller()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
