import Foundation
import SQLite3

// Only inspect executable names and a few subcommands in unclassified shell actions.
// Never run the command or return its contents to the UI or the diagnostic log.
enum CommandActivity {
  static func register(in database: OpaquePointer?) -> Bool {
    sqlite3_create_function_v2(
      database, "rem_command", 1, SQLITE_UTF8 | SQLITE_DETERMINISTIC, nil,
      { context, _, args in
        guard let value = args?[0], let text = sqlite3_value_text(value),
          sqlite3_value_bytes(value) <= 65536
        else {
          sqlite3_result_null(context)
          return
        }
        let result = CommandActivity.classify(String(cString: text))
        sqlite3_result_text(
          context, result, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
      }, nil, nil, nil) == SQLITE_OK
  }

  static func classify(_ command: String) -> String {
    var kind = "think"
    var word = ""
    var words: [String] = []
    var quote: Character?
    var escaped = false
    var piped = false
    var redirect = false
    func finishWord() {
      defer { word = "" }
      guard !word.isEmpty, words.count < 3 else { return }
      if words.isEmpty {
        if word == "command" || word == "env" || word == "builtin" { return }
        if let equal = word.firstIndex(of: "="), equal != word.startIndex,
          word[..<equal].allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" })
        {
          return
        }
      }
      words.append(word)
    }
    func finishStatement() {
      finishWord()
      defer {
        words.removeAll(keepingCapacity: true)
        redirect = false
      }
      guard let first = words.first, let name = first.split(separator: "/").last else { return }
      let option = words.dropFirst().first ?? ""
      if piped && !["rg", "grep", "egrep", "fgrep"].contains(name) { return }
      let action: String
      switch name {
      case "rg", "grep", "egrep", "fgrep", "ag", "find", "fd": action = "search"
      case "cat", "head", "tail", "nl", "less", "more", "ls", "tree", "wc", "stat", "diff":
        guard !redirect else { return }
        action = "read"
      case "git":
        switch option {
        case "grep": action = "search"
        case "show", "log", "diff", "status", "ls-files", "blame": action = "read"
        default: return
        }
      case "sed":
        if option == "-n" || option == "--quiet" {
          action = "read"
        } else if option.hasPrefix("-i") || option.hasPrefix("--in-place") {
          action = "write"
        } else {
          return
        }
      case "apply_patch": action = "write"
      default: return
      }
      if kind == "think" || action == "write" || (action == "search" && kind == "read") {
        kind = action
      }
    }
    // Shell quoting matters: a search example inside an argument is not a search.
    // Opaque heredocs and inline scripts stay unclassified.
    var previous: Character?
    for c in command {
      defer { previous = c }
      if escaped {
        escaped = false
        if c != "\n" && word.count < 256 { word.append(c) }
      } else if c == "\\" && quote != "'" {
        escaped = true
      } else if let q = quote {
        if c == q { quote = nil } else if word.count < 256 { word.append(c) }
      } else if c == "'" || c == "\"" || c == "\u{60}" {
        quote = c
      } else if c == "#" && word.isEmpty {
        break
      } else if c == "<" && previous == "<" {
        if words.first == "apply_patch" { return "write" }
        return kind
      } else if c == ">" || c == "<" {
        finishWord()
        redirect = true
      } else if c == ";" || c == "\n" || c == "&" || c == "|" {
        finishStatement()
        piped = c == "|" && previous != "|"
      } else if c.isWhitespace {
        finishWord()
      } else if word.count < 256 {
        word.append(c)
      }
    }
    if quote == nil && !escaped { finishStatement() }
    return kind
  }
}
