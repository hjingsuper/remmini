import Foundation
import SQLite3

struct Activity {
  var motion: Motion = .idle
  var running = 0
  var ok = false
  var observerSkipped = false
  var sampledAt = 0.0
}

// Read-only. The SQL result contains task status, timing and activity labels only.
final class TaskReader {
  static var defaultHome: URL {
    if let path = ProcessInfo.processInfo.environment["CODEX_HOME"], path.hasPrefix("/") {
      return URL(fileURLWithPath: path, isDirectory: true)
    }
    return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")
  }
  private var db: OpaquePointer?
  private var stmt: OpaquePointer?
  private let home: URL
  private let observerTurn: String?
  private let includeObserverTools: Bool
  init(
    home: URL = TaskReader.defaultHome,
    ignoringTurn: String? = nil, includeObserverTools: Bool = false
  ) {
    self.home = home
    self.observerTurn = ignoringTurn
    self.includeObserverTools = includeObserverTools
  }
  func disconnect() {
    sqlite3_finalize(stmt)
    stmt = nil
    sqlite3_close(db)
    db = nil
  }
  deinit { disconnect() }
  private func connect() -> Bool {
    if stmt != nil { return true }
    disconnect()
    let file = home.appendingPathComponent("state_5.sqlite")
    guard sqlite3_open_v2(file.path, &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil) == SQLITE_OK
    else { return false }
    sqlite3_busy_timeout(db, 200)
    let history = home.appendingPathComponent("thread_history_1.sqlite").absoluteString
      .replacingOccurrences(of: "'", with: "''")
    guard
      sqlite3_exec(db, "ATTACH DATABASE '\(history)?mode=ro' AS hist", nil, nil, nil) == SQLITE_OK,
      sqlite3_exec(db, "PRAGMA query_only=ON", nil, nil, nil) == SQLITE_OK,
      CommandActivity.register(in: db)
    else { return false }
    let sql = """
      WITH recent AS MATERIALIZED (
        SELECT id,updated_at FROM threads WHERE archived=0
        AND source IN ('vscode','exec','cli') AND coalesce(thread_source,'user')='user'
        AND attached_thread_parent_id IS NULL AND agent_nickname IS NULL
        ORDER BY updated_at DESC LIMIT 48
      ), choices AS MATERIALIZED (
        SELECT t.status,t.completed_at,r.updated_at,t.started_at,
          CASE WHEN t.status='inProgress' AND (t.turn_id IS NOT ?2 OR ?3) THEN (
            SELECT json_array(kind,coalesce(ended,created)) FROM (
              SELECT kind,seq,ended,created,first_value(kind) OVER head AS newest,
                     first_value(ended) OVER head AS last_end
              FROM (
                SELECT it.rollout_ordinal AS seq, it.completed_at_ms AS ended, it.created_at_ms AS created, CASE
                  WHEN item_type = 'sleep' THEN 'sleep'
                  WHEN item_type IN ('requestUserInput','userInputRequest','requestPermissions','approvalRequest') AND completed_at_ms IS NULL THEN 'wait'
                  WHEN item_type IN ('fileChange','applyPatch') THEN 'write'
                  WHEN item_type IN ('webSearch','webSearchCall') THEN 'search'
                  WHEN item_type IN ('fileRead','imageView','viewImage') THEN 'read'
                  WHEN item_type='commandExecution' THEN
                    coalesce((
                      SELECT CASE lower(json_extract(a.value,'$.type'))
                        WHEN 'read' THEN 'read' WHEN 'listfiles' THEN 'read'
                        WHEN 'search' THEN 'search' WHEN 'write' THEN 'write'
                        WHEN 'edit' THEN 'write' END
                      FROM json_each(it.item_json,'$.commandActions') a
                      WHERE lower(json_extract(a.value,'$.type')) IN ('read','listfiles','search','write','edit')
                      ORDER BY a.key DESC LIMIT 1
                    ), (
                      SELECT nullif(rem_command(json_extract(a.value,'$.command')),'think') AS recognized
                      FROM json_each(it.item_json,'$.commandActions') a
                      WHERE json_extract(a.value,'$.type')='unknown'
                      ORDER BY recognized IS NULL, a.key DESC LIMIT 1
                    ), CASE WHEN json_extract(it.item_json,'$.commandActions[0].type')='unknown'
                         THEN 'unclassified' ELSE 'think' END)
                  WHEN item_type IN ('mcpToolCall','dynamicToolCall') THEN
                    CASE
                      WHEN lower(json_extract(item_json,'$.tool')) GLOB '*request*input*' AND completed_at_ms IS NULL THEN 'wait'
                      WHEN lower(json_extract(item_json,'$.tool')) GLOB '*search*'
                        OR lower(json_extract(item_json,'$.tool')) GLOB '*web*run*'
                        OR lower(json_extract(item_json,'$.tool')) GLOB '*query*docs*' THEN 'search'
                      WHEN lower(json_extract(item_json,'$.tool')) GLOB '*apply*patch*'
                        OR lower(json_extract(item_json,'$.tool')) GLOB '*write*file*'
                        OR lower(json_extract(item_json,'$.tool')) GLOB '*edit*file*' THEN 'write'
                      WHEN lower(json_extract(item_json,'$.tool')) GLOB '*read*'
                        OR lower(json_extract(item_json,'$.tool')) GLOB '*view*image*' THEN 'read'
                      ELSE 'think' END
                  ELSE 'think' END AS kind
                FROM hist.thread_items AS it
                WHERE it.thread_id=t.thread_id AND it.turn_id=t.turn_id
                  AND (completed_at_ms IS NULL OR completed_at_ms >= ?1)
                  AND item_type NOT IN ('reasoning','agentMessage','userMessage','tokenCount')
                ORDER BY it.rollout_ordinal DESC LIMIT 6
              ) WINDOW head AS (ORDER BY seq DESC)
            )
            -- A completed unknown command must not mask a recognized sibling in a burst.
            ORDER BY CASE WHEN newest='unclassified' AND kind IN ('search','read','write')
                       AND abs(last_end-ended)<=350 THEN 0 ELSE 1 END, seq DESC LIMIT 1
          ) END AS event, t.turn_id = ?2 AS observer
        FROM recent r JOIN hist.thread_turns t ON t.thread_id=r.id AND t.rollout_ordinal=(
          SELECT last.rollout_ordinal FROM hist.thread_turns AS last WHERE last.thread_id=r.id
          ORDER BY last.rollout_ordinal DESC LIMIT 1
        )
      )
      SELECT status,completed_at,updated_at,json_extract(event,'$[0]') AS action,observer
      FROM choices
      -- The opt-in wake check follows its own tools while that turn is active.
      WHERE ?3=0 OR observer OR NOT EXISTS (
        SELECT 1 FROM choices WHERE observer AND status='inProgress'
      )
      -- Prefer the latest concrete action across threads. A generic in-progress
      -- turn can supply the fallback only when no more specific action survives.
      ORDER BY CASE WHEN action IN ('read','search','write','wait')
               THEN json_extract(event,'$[1]') ELSE -1 END DESC, started_at DESC
      """
    return sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK
  }
  func sample(now: Double = Date().timeIntervalSince1970) -> Activity {
    guard connect(), let stmt else { return Activity() }
    defer { sqlite3_reset(stmt) }
    // A short hold makes completed, sub-second tool actions readable.
    sqlite3_bind_int64(stmt, 1, Int64((now - 2.6) * 1000))
    if let observerTurn {
      sqlite3_bind_text(
        stmt, 2, observerTurn, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
    }
    sqlite3_bind_int(stmt, 3, includeObserverTools ? 1 : 0)
    var a = Activity()
    a.sampledAt = now
    var latest = 0.0
    while true {
      let rc = sqlite3_step(stmt)
      if rc == SQLITE_DONE {
        a.ok = true
        return a
      }
      guard rc == SQLITE_ROW else { return Activity() }
      // In the scoped check, gaps between tools count as idle. Real tools keep
      // their normal classification, timing and playback.
      if sqlite3_column_int(stmt, 4) == 1
        && (!includeObserverTools || sqlite3_column_type(stmt, 3) == SQLITE_NULL)
      {
        a.observerSkipped = true
        continue
      }
      let state = String(cString: sqlite3_column_text(stmt, 0))
      if state == "inProgress" && now - sqlite3_column_double(stmt, 2) < 14400 {
        let label = sqlite3_column_text(stmt, 3).map { String(cString: $0) } ?? "think"
        if label == "sleep" { continue }
        a.running += 1
        if a.running == 1 {
          switch label {
          case "wait": a.motion = .waiting
          case "write": a.motion = .coding
          case "search": a.motion = .searching
          case "read": a.motion = .reading
          default: a.motion = .thinking
          }
        }
      } else if a.running == 0 {
        let end = sqlite3_column_double(stmt, 1)
        if end > latest && now >= end && now - end < 3 {
          latest = end
          a.motion = state == "failed" ? .failed : (state == "completed" ? .review : .idle)
        }
      }
    }
  }
}
