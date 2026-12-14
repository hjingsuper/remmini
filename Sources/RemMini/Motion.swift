import Foundation

func ui(_ chinese: String, _ english: String) -> String {
  Locale.preferredLanguages.first?.hasPrefix("zh") == true ? chinese : english
}

enum Motion: Int, CaseIterable {
  case idle, right, left, wave, jump, failed, waiting, thinking, review
  case gazeA, gazeB, up, down, upRight, upLeft, downRight, downLeft
  case reading, coding, searching, nap

  static let directions: [Motion] = [
    .up, .upRight, .right, .downRight, .down, .downLeft, .left, .upLeft,
  ]
  var walking: Bool { Self.directions.contains(self) }
  var isGaze: Bool { self == .gazeA || self == .gazeB }
  var label: String {
    let chinese = [
      "待机", "向右跑", "向左跑", "挥手", "跳跃", "失败", "等待输入", "思考", "检查结果",
      "看向鼠标", "看向鼠标", "向上跑", "向下跑", "右上跑", "左上跑", "右下跑", "左下跑",
      "阅读", "写代码", "查找资料", "打瞌睡",
    ][rawValue]
    let english = [
      "Idle", "Run right", "Run left", "Wave", "Jump", "Failed", "Waiting", "Thinking", "Review",
      "Look", "Look", "Run up", "Run down", "Run up-right", "Run up-left", "Run down-right",
      "Run down-left", "Reading", "Coding", "Searching", "Napping",
    ][rawValue]
    return ui(chinese, english)
  }
  var timing: [Int] {
    switch self {
    case .idle: return [2010, 990, 1260, 2340]
    case .wave: return [140, 140, 140, 280]
    case .jump: return [175, 175, 175, 315]
    case .failed: return [280, 280, 280, 380]
    case .waiting: return [225, 225, 225, 335]
    case .thinking: return [180, 180, 180, 280]
    case .review: return [225, 225, 225, 355]
    case .reading: return [490, 380, 350, 560]
    case .coding: return [250, 210, 255, 180]
    case .searching: return [380, 340, 420, 360]
    case .nap: return [450, 1050, 1780, 1040]
    case .gazeA, .gazeB: return []
    default: return [120, 120, 120, 120]
    }
  }
  func frame(at elapsed: Double) -> Int {
    let durations = timing
    guard !durations.isEmpty else { return 0 }
    var ms = max(0, Int(elapsed * 1000)) % durations.reduce(0, +)
    for (i, duration) in durations.enumerated() {
      if ms < duration { return i }
      ms -= duration
    }
    return 0
  }
}

struct Pose: Equatable {
  let row: Motion
  let col: Int
  static func gaze(_ heading: Int) -> Pose {
    Pose(row: heading < 8 ? .gazeA : .gazeB, col: heading % 8)
  }
}

// AppKit screen coordinates have a positive vertical axis pointing upward.
func heading(x: Double, y: Double, divisions: Int, previous: Int? = nil) -> Int? {
  guard hypot(x, y) > 1 else { return previous }
  let radians = atan2(x, y)
  let step = 2 * Double.pi / Double(divisions)
  if let previous {
    let delta = abs((radians - Double(previous) * step).remainder(dividingBy: 2 * .pi))
    if delta < step * 0.57 { return previous }
  }
  return (Int((radians / step).rounded()) + divisions) % divisions
}

struct Playback {
  private var started = 0.0
  private var showing: Motion?
  private var manual: (action: Motion, end: Double)?
  private var demoStart: Double?
  static let tour: [Motion] = [.wave, .searching, .reading, .coding, .review, .jump, .nap]
  var playingDemo: Bool { demoStart != nil }
  mutating func demo(at time: Double) {
    demoStart = playingDemo ? nil : time
    manual = nil
    lastAwake = time
  }
  var isManual: Bool { manual != nil }
  private var hoverSince: Double?
  private var lastWave = -100.0
  private var hoverResponded = false
  private var lastAwake: Double
  private var lastGaze = -100.0
  private var gazeStart = -100.0
  private var nextGaze = 0.0
  private var angle: Int?
  private var lastPoint: CGPoint?
  var dragIndex: Int?
  var follow = true
  var hover = true
  var napDelay: Double = 180

  init(at now: Double, greet: Bool = true) {
    lastAwake = now
    if greet {
      manual = (.wave, now + 1.4)
      lastWave = now
    }
  }

  mutating func trigger(_ action: Motion, at now: Double, preview: Bool = false) {
    demoStart = nil
    let span = Double(action.timing.reduce(0, +)) / 1000
    manual = (action, now + (preview ? max(span, 2.5) : span))
    lastAwake = now
    if action == .wave { lastWave = now }
  }

  mutating func pointer(_ point: CGPoint, in box: CGRect, now: Double, dragging: Bool) {
    defer { lastPoint = point }
    if dragging {
      demoStart = nil
      lastAwake = now
      hoverSince = nil
      hoverResponded = true
      manual = nil
      angle = nil
      nextGaze = now + 0.6
      return
    }
    let dx = point.x - box.midX
    let dy = point.y - box.midY
    let dist = hypot(dx, dy)
    let inside = box.contains(point)
    let moved = lastPoint.map { hypot(point.x - $0.x, point.y - $0.y) > 1 } ?? false
    let near = dist <= max(280, box.width * 3.7)
    if moved && near { lastAwake = now }
    if inside {
      if hoverSince == nil { hoverSince = now }
      if hover && !hoverResponded && now - (hoverSince ?? now) >= 0.48 && now - lastWave >= 4 {
        hoverResponded = true
        if manual == nil && !playingDemo { trigger(.wave, at: now) }
      }
    } else {
      hoverSince = nil
      hoverResponded = false
    }
    if !follow || !near || dist < 4 {
      angle = nil
      return
    }
    if moved && now >= nextGaze {
      if angle == nil || now - lastGaze > 0.85 { gazeStart = now }
      angle = heading(x: dx, y: dy, divisions: 16, previous: angle)
      lastGaze = now
    }
  }

  mutating func pose(now: Double, task: Motion, reduced: Bool) -> Pose {
    if let start = demoStart {
      let elapsed = max(0, now - start)
      let index = Int(elapsed / 2.4)
      if index < Self.tour.count {
        let row = Self.tour[index]
        return Pose(
          row: row,
          col: reduced ? (row == .nap ? 2 : 0) : row.frame(at: elapsed - Double(index) * 2.4))
      }
      demoStart = nil
      lastAwake = now
    }
    if task != .idle { lastAwake = now }
    if let action = manual, now >= action.end { manual = nil }
    if now - lastGaze > 0.85 { angle = nil }
    if task != .idle && angle != nil && now - gazeStart >= 1.25 {
      // Continuous cursor movement must not pin a working pet to a still frame.
      angle = nil
      nextGaze = now + 2.0
    }
    let row: Motion
    if let index = dragIndex {
      row = Motion.directions[index]
    } else if let action = manual {
      row = action.action
    } else if follow && !reduced, let angle,
      [.idle, .thinking, .reading, .coding, .searching].contains(task)
    {
      return Pose.gaze(angle)
    } else if task == .idle && napDelay > 0 && now - lastAwake >= napDelay {
      row = .nap
    } else {
      row = task
    }
    if row != showing {
      if !(row.walking && showing?.walking == true) { started = now }
      showing = row
    }
    let col = reduced ? (row == .nap ? 2 : 0) : row.frame(at: now - started)
    return Pose(row: row, col: col)
  }
}
