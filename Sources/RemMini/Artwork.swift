import AppKit
import ImageIO
import UniformTypeIdentifiers

struct ArtworkError: LocalizedError {
  let errorDescription: String?
  init(_ message: String) { errorDescription = message }
}

struct Artwork {
  let cells: [[NSImage]]
  let hasActivities: Bool
  static let size = NSSize(width: 192, height: 208)

  static func frameCount(_ motion: Motion) -> Int { motion.isGaze ? 8 : 4 }

  init() {
    hasActivities = true
    cells = Motion.allCases.map { row in
      (0..<Self.frameCount(row)).map { NSImage(cgImage: Sprout.frame(row, $0), size: Self.size) }
    }
  }

  // Import only the two images. Metadata, scripts and executables are never loaded.
  init(source: URL) throws {
    guard source.isFileURL else { throw ArtworkError("Choose a local file or folder.") }
    let fm = FileManager.default
    func find(_ directory: URL, _ stem: String) -> URL? {
      ["webp", "png"].map { directory.appendingPathComponent("\(stem).\($0)") }
        .first { fm.fileExists(atPath: $0.path) }
    }
    var folder: ObjCBool = false
    guard fm.fileExists(atPath: source.path, isDirectory: &folder) else {
      throw ArtworkError("The selected artwork is missing.")
    }
    let file: URL
    if folder.boolValue {
      let directory =
        source.pathExtension == "app" ? source.appendingPathComponent("Contents/Resources") : source
      guard
        let sheet = find(directory, "spritesheet")
          ?? find(directory.appendingPathComponent("Rem"), "spritesheet")
      else {
        throw ArtworkError("Choose a V3 spritesheet or the folder containing it.")
      }
      file = sheet
    } else {
      file = source
    }
    let parent = file.deletingLastPathComponent()
    let extra =
      find(parent, "activities")
      ?? (parent.lastPathComponent == "Rem"
        ? find(parent.deletingLastPathComponent(), "activities") : nil)
    let base = try Self.decode(file, width: 1536, height: 3536)
    let activities = try extra.map { try Self.decode($0, width: 768, height: 832) }
    hasActivities = activities != nil
    cells = try Motion.allCases.map { motion in
      let extraRow = motion.rawValue >= Motion.reading.rawValue
      let image: CGImage
      let row: Int
      if extraRow, let activities {
        image = activities
        row = motion.rawValue - Motion.reading.rawValue
      } else {
        image = base
        row =
          extraRow
          ? (motion == .nap ? Motion.idle.rawValue : Motion.thinking.rawValue) : motion.rawValue
      }
      return try (0..<Self.frameCount(motion)).map { column in
        let rect = CGRect(x: 192 * column, y: 208 * row, width: 192, height: 208)
        guard let tile = image.cropping(to: rect), Self.hasInk(tile) else {
          throw ArtworkError("Empty frame in row \(row + 1), column \(column + 1).")
        }
        return NSImage(cgImage: tile, size: Self.size)
      }
    }
  }

  private static func decode(_ url: URL, width: Int, height: Int) throws -> CGImage {
    let info = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
    guard info.isRegularFile == true, let size = info.fileSize, size <= 20 * 1024 * 1024,
      let src = CGImageSourceCreateWithURL(url as CFURL, nil), CGImageSourceGetCount(src) == 1,
      let type = CGImageSourceGetType(src) as String?,
      [UTType.png.identifier, UTType.webP.identifier].contains(type),
      let properties = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
      properties[kCGImagePropertyPixelWidth] as? Int == width,
      properties[kCGImagePropertyPixelHeight] as? Int == height,
      let image = CGImageSourceCreateImageAtIndex(
        src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
      image.width == width, image.height == height
    else {
      throw ArtworkError(
        "\(url.lastPathComponent) requires a single \(width) × \(height) PNG or WebP image up to 20 MiB."
      )
    }
    return image
  }

  private static func hasInk(_ image: CGImage) -> Bool {
    var rgba = [UInt8](repeating: 0, count: 192 * 208 * 4)
    return rgba.withUnsafeMutableBytes { bytes in
      guard
        let g = CGContext(
          data: bytes.baseAddress, width: 192, height: 208, bitsPerComponent: 8,
          bytesPerRow: 192 * 4, space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return false }
      g.draw(image, in: CGRect(origin: .zero, size: size))
      return stride(from: 3, to: bytes.count, by: 4).contains(where: { bytes[$0] > 0 })
    }
  }
}
