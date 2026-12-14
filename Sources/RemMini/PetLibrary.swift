import CryptoKit
import Foundation

/// Community packs contain data only. Never unpack paths supplied by a contributor.
struct PetLibrary {
  static let base = "https://hjingsuper.github.io/remmini/pets/"
  static let maxSize = 41 * 1024 * 1024
  let root: URL

  init(home: URL = URL(fileURLWithPath: NSHomeDirectory())) {
    root = home.appendingPathComponent("Library/Application Support/RemMini", isDirectory: true)
  }

  static func valid(_ id: String) -> Bool {
    id.utf8.count <= 48
      && id.range(of: #"^[a-z][a-z0-9]*(?:-[a-z0-9]+)*\z"#, options: .regularExpression) != nil
  }

  static func requested(_ url: URL) -> String? {
    guard url.scheme == "remmini", url.host == "install",
      let id = url.pathComponents.last, valid(id), url.absoluteString == "remmini://install/" + id
    else { return nil }
    return id
  }

  private var selection: URL { root.appendingPathComponent("selected") }
  var selected: String? {
    guard let id = try? String(contentsOf: selection, encoding: .utf8), Self.valid(id) else {
      return nil
    }
    return id
  }
  var installed: [String] {
    let names =
      (try? FileManager.default.contentsOfDirectory(
        atPath: root.appendingPathComponent("Pets").path)) ?? []
    return names.filter {
      Self.valid($0)
        && FileManager.default.fileExists(
          atPath: folder($0).appendingPathComponent("pet.json").path)
    }.sorted()
  }
  func folder(_ id: String) -> URL {
    root.appendingPathComponent("Pets", isDirectory: true).appendingPathComponent(
      id, isDirectory: true)
  }
  func select(_ id: String?) throws {
    if let id {
      guard Self.valid(id) else { throw ArtworkError("Invalid pet ID") }
      try id.write(to: selection, atomically: true, encoding: .utf8)
    } else if selected != nil {
      try FileManager.default.removeItem(at: selection)
    }
  }

  // Only the three flat, uncompressed ZIP entries produced by the gallery are accepted.
  private static func unpack(_ data: Data, id: String) throws -> [String: Data] {
    let invalid = ArtworkError("Invalid V3 package")
    var files = [String: Data]()
    var offset = 0
    func uint(_ at: Int, _ n: Int = 2) -> Int {
      var value = 0
      for i in 0..<n { value |= Int(data[offset + at + i]) << (8 * i) }
      return value
    }
    let expected = ["spritesheet.webp", "activities.webp", "pet.json"]
    for _ in expected {
      guard offset + 30 <= data.count, uint(0, 4) == 0x0403_4b50, uint(6) == 0, uint(8) == 0,
        uint(18, 4) == uint(22, 4), uint(28) == 0
      else { throw invalid }
      let nameEnd = offset + 30 + uint(26)
      let end = nameEnd + uint(18, 4)
      guard end <= data.count,
        let name = String(data: data[offset + 30..<nameEnd], encoding: .utf8),
        expected.contains(name), files[name] == nil,
        end - nameEnd <= (name == "pet.json" ? 8192 : 20 * 1024 * 1024)
      else { throw invalid }
      files[name] = data.subdata(in: nameEnd..<end)
      offset = end
    }
    guard offset + 4 <= data.count, uint(0, 4) == 0x0201_4b50,
      let manifest = files["pet.json"],
      let info = try JSONSerialization.jsonObject(with: manifest) as? [String: Any],
      info["id"] as? String == id, info["spriteVersionNumber"] as? Int == 3,
      info["spritesheetPath"] as? String == "spritesheet.webp"
    else { throw invalid }
    return files
  }

  func install(_ id: String, zip: Data, sha: String) throws -> URL {
    guard Self.valid(id), zip.count <= Self.maxSize,
      SHA256.hash(data: zip).map({ String(format: "%02x", $0) }).joined() == sha
    else { throw ArtworkError("Invalid ID, size or SHA-256 mismatch") }
    let files = try Self.unpack(zip, id: id)
    let dest = folder(id)
    let fm = FileManager.default
    if fm.fileExists(atPath: dest.path) {
      for (name, data) in files {
        guard (try? Data(contentsOf: dest.appendingPathComponent(name))) == data else {
          throw ArtworkError("An existing pack differs. Kept the original at " + dest.path)
        }
      }
    } else {
      let stage = dest.deletingLastPathComponent().appendingPathComponent("." + UUID().uuidString)
      try fm.createDirectory(at: stage, withIntermediateDirectories: true)
      defer { try? fm.removeItem(at: stage) }
      for (name, data) in files {
        try data.write(to: stage.appendingPathComponent(name), options: .withoutOverwriting)
      }
      guard try Artwork(source: stage).hasActivities else {
        throw ArtworkError("Missing activity sheet")
      }
      try fm.moveItem(at: stage, to: dest)
    }
    try select(id)
    return dest
  }

  func download(_ id: String) async throws -> URL {
    guard Self.valid(id) else { throw ArtworkError("Invalid pet ID") }
    let base = Self.base + id + "/" + id + "-v3.zip"
    @Sendable func get(_ suffix: String, limit: Int) async throws -> Data {
      let request = URLRequest(
        url: URL(string: base + suffix)!, cachePolicy: .reloadIgnoringLocalCacheData,
        timeoutInterval: 45)
      let (file, response) = try await URLSession.shared.download(for: request)
      defer { try? FileManager.default.removeItem(at: file) }
      guard (response as? HTTPURLResponse)?.statusCode == 200, response.url == request.url,
        let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= limit
      else { throw ArtworkError("Unable to download " + id) }
      return try Data(contentsOf: file)
    }
    async let sum = get(".sha256", limit: 128)
    async let zip = get("", limit: Self.maxSize)
    let sha = String(decoding: try await sum, as: UTF8.self).trimmingCharacters(
      in: .whitespacesAndNewlines)
    let contents = try await zip
    return try await MainActor.run { try install(id, zip: contents, sha: sha) }
  }
}
