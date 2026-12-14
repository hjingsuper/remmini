import AppKit
import CryptoKit
import SQLite3

@main enum Verify {
  static func main() throws {
    let args = Array(CommandLine.arguments.dropFirst())
    precondition(PetLibrary.requested(URL(string: "remmini://install/new-pet-12")!) == "new-pet-12")
    for bad in [
      "remmini://install/../oops", "remmini://install/test?src=other", "remmini://other/name",
      "remmini://install/x%2Fy",
    ] {
      precondition(PetLibrary.requested(URL(string: bad)!) == nil)
    }
    if args.first == "--archive", args.count == 3 {
      let sandbox = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
      defer { try? FileManager.default.removeItem(at: sandbox) }
      let library = PetLibrary(home: sandbox)
      let bytes = try Data(contentsOf: URL(fileURLWithPath: args[2]))
      let digest = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
      let id = args[1]
      let folder = try library.install(id, zip: bytes, sha: digest)
      precondition(library.selected == id && library.installed == [id])
      _ = try library.install(id, zip: bytes, sha: digest)
      precondition((try? library.install("wrong-" + id, zip: bytes, sha: digest)) == nil)
      precondition((try? library.install(id, zip: bytes, sha: "bad")) == nil)
      precondition(library.selected == id)
      let file = folder.appendingPathComponent("activities.webp")
      try Data("keep".utf8).write(to: file)
      precondition((try? library.install(id, zip: bytes, sha: digest)) == nil)
      precondition((try? Data(contentsOf: file)) == Data("keep".utf8))
      try library.select(nil)
      precondition(library.selected == nil)
      print("Passed: isolated V3 installation, selection, integrity and overwrite protection")
      return
    }
    let art = Artwork()
    precondition(art.cells.count == 21 && art.cells.flatMap { $0 }.count == 92)
    for (r, strip) in art.cells.enumerated() {
      precondition(
        Set(strip.compactMap { $0.tiffRepresentation }).count == strip.count,
        "Repeated image in row \(r)")
      for i in strip.indices {
        let frame = Sprout.frame(Motion(rawValue: r)!, i)
        // Sprout's RGBA bitmap must have a transparent border, including at jump height.
        let pixels = frame.dataProvider!.data! as Data
        func transparent(_ x: Int, _ y: Int) -> Bool {
          pixels[y * frame.bytesPerRow + x * 4 + 3] == 0
        }
        precondition((0..<192).allSatisfy { transparent($0, 0) && transparent($0, 207) })
        precondition((0..<208).allSatisfy { transparent(0, $0) && transparent(191, $0) })
      }
    }
    if let file = args.first(where: { $0 != "--live" }) {
      let loaded = try Artwork(source: URL(fileURLWithPath: file))
      precondition(loaded.cells.map(\.count) == art.cells.map(\.count))
      if !loaded.hasActivities {
        for (action, replacement) in [
          (Motion.coding, Motion.thinking), (.reading, .thinking), (.searching, .thinking),
          (.nap, .idle),
        ] {
          precondition(
            loaded.cells[action.rawValue][1].tiffRepresentation
              == loaded.cells[replacement.rawValue][1].tiffRepresentation)
        }
      }
      print("Passed: local artwork. Extension sheet loaded:", loaded.hasActivities)
    }
    var tour = Playback(at: 0, greet: false)
    tour.demo(at: 0)
    for (i, action) in Playback.tour.enumerated() {
      precondition(tour.pose(now: Double(i) * 2.4 + 0.1, task: .idle, reduced: false).row == action)
    }
    precondition(tour.pose(now: 17, task: .coding, reduced: false).row == .coding)
    precondition(!tour.playingDemo)
    tour.demo(at: 20)
    tour.trigger(.wave, at: 20.1)
    precondition(!tour.playingDemo)
    for m in Motion.allCases where !m.isGaze {
      precondition(m.timing.count == 4)
      let times = (0..<m.timing.reduce(0, +)).map { m.frame(at: Double($0) / 1000) }
      precondition(Set(times) == Set(0...3))
    }
    let directions: [Motion] = [
      .up, .upRight, .right, .downRight, .down, .downLeft, .left, .upLeft,
    ]
    let box = CGRect(x: -48, y: -52, width: 96, height: 104)
    for i in 0..<16 {
      let angle = Double(i) * Double.pi / 8
      var p = Playback(at: 0, greet: false)
      let xy = CGPoint(x: 200 * sin(angle), y: 200 * cos(angle))
      p.pointer(CGPoint(x: 900, y: 900), in: box, now: 0, dragging: false)
      p.pointer(xy, in: box, now: 1, dragging: false)
      let gaze = p.pose(now: 1, task: .idle, reduced: false)
      precondition(gaze.row.rawValue == 9 + i / 8 && gaze.col == i % 8)
      precondition(p.pose(now: 1.9, task: .thinking, reduced: false).row == .thinking)
      if i % 2 == 0 {
        p.dragIndex = heading(x: xy.x, y: xy.y, divisions: 8)
        precondition(p.pose(now: 2, task: .coding, reduced: false).row == directions[i / 2])
        p.dragIndex = nil
        precondition(p.pose(now: 3, task: .coding, reduced: false).row == .coding)
      }
    }
    var p = Playback(at: 0)
    func check(_ t: Double, _ task: Motion, _ expected: Motion) {
      let pose = p.pose(now: t, task: task, reduced: false)
      precondition(pose.row == expected, "\(t) expected \(expected) got \(pose)")
    }
    check(0, .thinking, .wave)
    check(1.35, .reading, .wave)
    check(1.45, .reading, .reading)
    p.pointer(.zero, in: box, now: 5, dragging: false)
    p.pointer(.zero, in: box, now: 5.55, dragging: false)
    check(5.56, .thinking, .wave)
    check(6.3, .thinking, .thinking)
    p.pointer(.zero, in: box, now: 12, dragging: false)
    check(12, .thinking, .thinking)
    p.pointer(CGPoint(x: 150, y: 0), in: box, now: 13, dragging: false)
    check(13, .thinking, .gazeA)
    p.pointer(CGPoint(x: 156, y: 2), in: box, now: 13.7, dragging: false)
    p.pointer(CGPoint(x: 167, y: 7), in: box, now: 14.4, dragging: false)
    check(14.4, .thinking, .thinking)
    check(194.3, .idle, .idle)
    check(194.5, .idle, .nap)
    p.pointer(CGPoint(x: 195, y: 5), in: box, now: 195, dragging: false)
    check(195, .idle, .gazeA)
    check(196, .idle, .idle)
    check(400, .idle, .nap)
    check(401, .waiting, .waiting)
    // A chain of short tool actions must replace a natural nap without a manual preview.
    var waking = Playback(at: 0, greet: false)
    precondition(waking.pose(now: 180, task: .idle, reduced: false).row == .nap)
    for (step, work) in [Motion.searching, .reading, .coding].enumerated() {
      let start = 181.0 + Double(step) * 2
      let first = waking.pose(now: start, task: work, reduced: false)
      precondition(first.row == work && first.col == 0 && !waking.isManual)
      let frames = (0..<60).map { i in
        waking.pose(now: start + Double(i) / 30, task: work, reduced: false).col
      }
      precondition(Set(frames) == Set(0...3))
    }
    precondition(waking.pose(now: 187, task: .idle, reduced: false).row == .idle)
    // Every supported tool pose can also be the first action after a nap.
    for task in [Motion.searching, .reading, .coding] {
      var pet = Playback(at: 1, greet: false)
      let before = pet.pose(now: 181, task: .idle, reduced: false)
      let first = pet.pose(now: 182, task: task, reduced: false)
      precondition(before.row == .nap && first.row == task && first.col == 0)
      precondition(pet.pose(now: 361.9, task: .idle, reduced: false).row == .idle)
      precondition(pet.pose(now: 362, task: .idle, reduced: false).row == .nap)
    }
    p.trigger(.jump, at: 402)
    check(402.5, .coding, .jump)
    check(403, .coding, .coding)
    for i in 0...6000 { check(500 + Double(i) / 10, .thinking, .thinking) }
    precondition(p.pose(now: 1200, task: .searching, reduced: true).col == 0)
    var disabled = Playback(at: 0, greet: false)
    disabled.follow = false
    disabled.hover = false
    disabled.napDelay = 0
    disabled.pointer(.zero, in: box, now: 0, dragging: false)
    disabled.pointer(CGPoint(x: 30, y: 30), in: box, now: 1, dragging: false)
    precondition(disabled.pose(now: 1, task: .reading, reduced: false).row == .reading)
    precondition(disabled.pose(now: 900, task: .idle, reduced: false).row == .idle)
    disabled.follow = true
    disabled.pointer(CGPoint(x: 100, y: 50), in: box, now: 901, dragging: false)
    for m in [Motion.waiting, .review, .failed] {
      precondition(disabled.pose(now: 901, task: m, reduced: false).row == m)
    }
    precondition(disabled.pose(now: 901, task: .thinking, reduced: true).row == .thinking)
    disabled.trigger(.coding, at: 902, preview: true)
    precondition(disabled.pose(now: 904, task: .searching, reduced: false).row == .coding)
    precondition(disabled.pose(now: 905, task: .searching, reduced: false).row == .searching)
    print(
      "Passed: 92 displayed cells, 19 loops, 16 headings, 8 drag directions, greeting, hover, work recovery, nap, wake, 600 seconds virtual time"
    )

    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let invalid = root.appendingPathComponent("spritesheet.png")
    try Data("not an image".utf8).write(to: invalid)
    precondition((try? Artwork(source: root)) == nil)
    precondition((try? Artwork(source: invalid)) == nil)
    precondition(
      (try? Artwork(source: URL(string: "https://example.invalid/spritesheet.png")!)) == nil)
    precondition(!TaskReader(home: root).sample().ok)
    precondition(
      !FileManager.default.fileExists(atPath: root.appendingPathComponent("state_5.sqlite").path))
    var db: OpaquePointer?
    precondition(sqlite3_open(root.appendingPathComponent("state_5.sqlite").path, &db) == SQLITE_OK)
    defer { sqlite3_close(db) }
    func run(_ sql: String) {
      precondition(
        sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, String(cString: sqlite3_errmsg(db)))
    }
    run(
      """
          ATTACH DATABASE '\(root.appendingPathComponent("thread_history_1.sqlite").path)' AS hist;
          CREATE TABLE threads(id TEXT PRIMARY KEY,updated_at INTEGER,archived INTEGER DEFAULT 0,source TEXT DEFAULT 'vscode',thread_source TEXT DEFAULT 'user',attached_thread_parent_id TEXT,agent_nickname TEXT);
          INSERT INTO threads(id,updated_at) VALUES ('one',1000);
          INSERT INTO threads(id,updated_at,archived) VALUES ('two',1000,1);
          INSERT INTO threads(id,updated_at,thread_source) VALUES ('three',1000,'automation');
          INSERT INTO threads(id,updated_at,attached_thread_parent_id) VALUES ('four',1000,'one');
          CREATE TABLE hist.thread_turns(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,status TEXT,started_at INTEGER,completed_at INTEGER);
          CREATE TABLE hist.thread_items(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,item_type TEXT,completed_at_ms INTEGER,item_json TEXT,created_at_ms INTEGER DEFAULT 0);
          INSERT INTO hist.thread_turns VALUES ('two','b',1,'inProgress',999,NULL),('three','c',1,'inProgress',999,NULL),('four','d',1,'inProgress',999,NULL);
      """)
    let reader = TaskReader(home: root)
    func expect(_ mode: Motion, time: Double = 1000) {
      let a = reader.sample(now: time)
      precondition(a.ok && a.motion == mode, "Wanted \(mode), got \(a)")
    }
    var order = 1
    func item(_ name: String, _ data: String = "{}", end: String = "NULL") {
      order += 1
      run(
        "INSERT INTO hist.thread_items VALUES ('one','a',\(order),'\(name)',\(end),'\(data)',999000)"
      )
    }
    expect(.idle)
    run("INSERT INTO hist.thread_turns VALUES ('one','a',1,'inProgress',999,NULL)")
    expect(.thinking)
    item("commandExecution", #"{"commandActions":[{"type":"read"}]}"#, end: "999500")
    expect(.reading)
    expect(.thinking, time: 1003)
    item("commandExecution", #"{"commandActions":[{"type":"search"}]}"#)
    expect(.searching)
    item("fileChange")
    expect(.coding)
    item("reasoning")
    expect(.coding)
    item("webSearch")
    expect(.searching)
    item("requestUserInput")
    expect(.waiting)
    item("commandExecution")
    expect(.thinking)
    // Real shell sessions can prefix a file operation with exported variables and cd.
    func command(_ text: String) throws {
      run("UPDATE hist.thread_items SET completed_at_ms=980000 WHERE completed_at_ms IS NOT NULL")
      let value = ["commandActions": [["type": "unknown", "command": text]]]
      let json = String(decoding: try JSONSerialization.data(withJSONObject: value), as: UTF8.self)
      item("commandExecution", json.replacingOccurrences(of: "'", with: "''"), end: "999950")
    }
    try command("export LOCAL_TEST=1\nA=x; B=y; cd 'a b'; nl -ba sample.swift | sed -n '1,90p'")
    expect(.reading)
    try command("export LOCAL_TEST=1\ncd dir && /usr/bin/rg -n 'a; b' Sources | head -12")
    expect(.searching)
    try command("export LOCAL_TEST='a; rg x'\ncd .; sed -n '1,24p' source")
    expect(.reading)
    try command("cd .; git grep sample")
    expect(.searching)
    try command("SAMPLE=value git diff --stat")
    expect(.reading)
    try command("echo 'do not run; rg --files'; printf 'cat x'")
    expect(.thinking)
    try command("python3 - <<'EOF'\nrg search\nEOF")
    expect(.thinking)
    try command("cd .; swift build | head")
    expect(.thinking)
    try command("sed -i 's/a/b/' file")
    expect(.coding)
    try command("cat > file <<'END'\nrg search\nEND")
    expect(.thinking)
    item(
      "commandExecution",
      #"{"commandActions":[{"type":"unknown","command":"cd dir"},{"type":"search"}]}"#)
    expect(.searching)
    item("commandExecution", #"{"commandActions":[{"type":"search"}]}"#, end: "999760")
    item(
      "commandExecution", #"{"commandActions":[{"type":"unknown","command":"python3 -V"}]}"#,
      end: "999950")
    expect(.searching)
    item(
      "commandExecution", #"{"commandActions":[{"type":"unknown","command":"swift build"}]}"#,
      end: "1000800")
    expect(.thinking, time: 1001)
    item("commandExecution", #"{"commandActions":[{"type":"read"}]}"#, end: "1000900")
    expect(.reading, time: 1001)
    item("commandExecution", #"{"commandActions":[{"type":"unknown","command":"swift test"}]}"#)
    expect(.thinking, time: 1001)
    item("mcpToolCall", #"{"tool":"read_file"}"#)
    expect(.reading)
    item("mcpToolCall", #"{"tool":"apply_patch"}"#)
    expect(.coding)
    item("mcpToolCall", #"{"tool":"search_docs"}"#)
    expect(.searching)
    item("sleep")
    expect(.idle)
    let monitoring = TaskReader(home: root, ignoringTurn: "a")
    item("fileChange")
    expect(.coding)
    let quiet = monitoring.sample(now: 1000)
    precondition(quiet.ok && quiet.observerSkipped && quiet.running == 0 && quiet.motion == .idle)
    var quietPet = Playback(at: 800, greet: false)
    precondition(quietPet.pose(now: 1000, task: quiet.motion, reduced: false).row == .nap)
    run("INSERT INTO threads(id,updated_at) VALUES ('work',1000)")
    run("INSERT INTO hist.thread_turns VALUES ('work','w',1,'inProgress',998,NULL)")
    run("INSERT INTO hist.thread_items VALUES ('work','w',2,'webSearch',NULL,'{}',998000)")
    let active = monitoring.sample(now: 1000)
    precondition(
      active.ok && active.observerSkipped && active.running == 1 && active.motion == .searching)
    precondition(quietPet.pose(now: 1001, task: active.motion, reduced: false).row == .searching)
    precondition(quietPet.pose(now: 1002, task: quiet.motion, reduced: false).row == .idle)
    run("UPDATE hist.thread_turns SET status='completed',completed_at=990 WHERE turn_id='w'")
    run("UPDATE hist.thread_turns SET status='completed',completed_at=1000 WHERE turn_id='a'")
    expect(.review)
    expect(.idle, time: 1004)
    run("UPDATE hist.thread_turns SET status='failed' WHERE turn_id='a'")
    expect(.failed)
    run("UPDATE hist.thread_turns SET status='interrupted' WHERE turn_id='a'")
    expect(.idle)
    run("INSERT INTO hist.thread_turns VALUES ('one','next',20,'inProgress',1000,NULL)")
    let next = monitoring.sample(now: 1000)
    precondition(next.ok && !next.observerSkipped && next.running == 1 && next.motion == .thinking)
    let exercise = TaskReader(home: root, ignoringTurn: "next", includeObserverTools: true)
    let betweenTools = exercise.sample(now: 1000)
    precondition(betweenTools.ok && betweenTools.observerSkipped && betweenTools.running == 0)
    run("INSERT INTO hist.thread_items VALUES ('one','next',21,'webSearch',1000100,'{}',1000000)")
    let withTool = exercise.sample(now: 1001)
    precondition(withTool.ok && !withTool.observerSkipped && withTool.motion == .searching)
    precondition(reader.sample(now: 1001).motion == withTool.motion)
    precondition(exercise.sample(now: 1003).observerSkipped)
    precondition(reader.sample(now: 1003).motion == .thinking)
    // A newer conversation that is only thinking must not hide an older one's tool.
    run("INSERT INTO hist.thread_turns VALUES ('work','parallel',22,'inProgress',1001,NULL)")
    let two = reader.sample(now: 1001)
    precondition(
      two.ok && two.running == 2 && two.motion == .searching, "Search masked by other task")
    let scoped = exercise.sample(now: 1001)
    precondition(scoped.running == 1 && scoped.motion == .searching)
    precondition(exercise.sample(now: 1004).running == 0)
    run(
      "INSERT INTO hist.thread_items VALUES ('work','parallel',23,'fileRead',1001200,'{}',1001100)")
    expect(.reading, time: 1001.5)
    run("INSERT INTO hist.thread_items VALUES ('one','next',24,'fileChange',1001500,'{}',1001400)")
    expect(.coding, time: 1001.6)
    expect(.thinking, time: 1005)
    run("INSERT INTO hist.thread_items VALUES ('work','parallel',25,'webSearch',NULL,'{}',1005500)")
    expect(.searching, time: 1006)
    run("INSERT INTO hist.thread_items VALUES ('one','next',26,'fileRead',NULL,'{}',1006100)")
    expect(.reading, time: 1006.2)
    // A completed thread cannot retain priority over a still running one.
    run("UPDATE hist.thread_turns SET status='completed',completed_at=1007 WHERE turn_id='next'")
    let remaining = reader.sample(now: 1007.2)
    precondition(remaining.running == 1 && remaining.motion == .searching)
    precondition(exercise.sample(now: 1007.2).motion == .searching)
    // A real fileChange classification must wake the pet even when another turn ended.
    run(
      "UPDATE hist.thread_turns SET status='completed',completed_at=1008 WHERE turn_id='parallel'")
    var editing = Playback(at: 1010, greet: false)
    let idleBeforeEdit = reader.sample(now: 1200)
    precondition(idleBeforeEdit.ok && idleBeforeEdit.running == 0 && idleBeforeEdit.motion == .idle)
    precondition(editing.pose(now: 1200, task: idleBeforeEdit.motion, reduced: false).row == .nap)
    run("INSERT INTO hist.thread_turns VALUES ('one','edit',30,'inProgress',1201,NULL)")
    run("INSERT INTO hist.thread_items VALUES ('one','edit',31,'fileChange',1201100,'{}',1201080)")
    let edit = reader.sample(now: 1201.4)
    precondition(edit.ok && edit.running == 1 && edit.motion == .coding)
    precondition(editing.pose(now: 1201.4, task: edit.motion, reduced: false).row == .coding)
    let afterEdit = reader.sample(now: 1204.0)
    precondition(afterEdit.running == 1 && afterEdit.motion == .thinking)
    precondition(editing.pose(now: 1204, task: afterEdit.motion, reduced: false).row == .thinking)
    print("Passed: wake from nap, tool transitions, parallel turns and return to thinking")
    reader.disconnect()
    precondition(reader.sample(now: 1204).ok)
    print("Passed: demo, import validation and isolated task history")
    if args.contains("--live") {
      let live = TaskReader().sample()
      precondition(live.ok, "Local Codex task data unavailable")
      print("Live tasks", live.running, "state", live.motion.label)
    }
  }
}
