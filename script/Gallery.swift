import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Derive the web preview, GIFs and compatibility sheet from the same V3 cells.
@main enum Gallery {
  static func load(_ path: String, width: Int, height: Int) -> CGImage {
    let url = URL(fileURLWithPath: path)
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
      image.width == width, image.height == height else { fatalError("Invalid sheet: \(path)") }
    return image
  }

  static func main() throws {
    let id = CommandLine.arguments[1]
    let isRem = id == "rem-xl"
    precondition(isRem || id == "sprout-mini")
    let sheet = load("v3/spritesheet.webp", width: 1536, height: 3536)
    let extras = load("v3/activities.webp", width: 768, height: 832)
    let tile = CGRect(x: 0, y: 0, width: 192, height: 208)
    func cell(_ row: Int, _ col: Int) -> CGImage {
      let source = row < 17 ? sheet : extras
      let rect = tile.offsetBy(dx: CGFloat(192 * col), dy: CGFloat(208 * (row % 17)))
      return source.cropping(to: rect)!
    }
    func json(_ object: Any, _ path: String) throws {
      let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .prettyPrinted])
      try data.write(to: URL(fileURLWithPath: path))
    }
    for version in [2, 3] {
      try json([
        "id": id, "displayName": isRem ? "雷姆" : "小芽",
        "description": isRem ? "雷姆 · RemMini 非官方同人桌宠，支持 16 向视线。" : "小芽 · 头顶两片嫩叶的桌宠，支持 16 向视线。",
        "spritesheetPath": "spritesheet.webp", "spriteVersionNumber": version,
      ] as [String: Any], "v\(version)/pet.json")
    }

    let v2 = CGContext(
      data: nil, width: 1536, height: 2288, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // V2 has variable-length loops, a neutral cell at (0,6) and two full gaze strips.
    let six = [0, 1, 2, 3, 2, 1], eight = [0, 1, 2, 3, 0, 1, 2, 3]
    let plan = [six + [6], eight, eight, [0, 1, 2, 3], [0, 1, 2, 3, 0], eight,
                six, six, six, Array(0...7), Array(0...7)]
    for (row, columns) in plan.enumerated() {
      for (col, original) in columns.enumerated() {
        v2.draw(cell(row, original), in: tile.offsetBy(dx: CGFloat(192 * col), dy: CGFloat(208 * (10 - row))))
      }
    }
    let png = CGImageDestinationCreateWithURL(
      URL(fileURLWithPath: "compat.png") as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(png, v2.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(png))

    var times: [String: [Int]] = [:]
    for motion in Motion.allCases where motion != .gazeB {
      let name = motion.isGaze ? "gaze" : String(describing: motion)
      let timing = motion.isGaze ? [Int](repeating: 180, count: 16) : motion.timing
      times[name] = [motion.rawValue] + timing
      let url = URL(fileURLWithPath: "gifs/\(name).gif")
      let gif = CGImageDestinationCreateWithURL(
        url as CFURL, UTType.gif.identifier as CFString, timing.count, nil)!
      CGImageDestinationSetProperties(
        gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
      for (i, ms) in timing.enumerated() {
        let frame = cell(motion.rawValue + i / 8, i % 8)
        let props = [kCGImagePropertyGIFDelayTime: Double(ms) / 1000]
        CGImageDestinationAddImage(gif, frame, [kCGImagePropertyGIFDictionary: props] as CFDictionary)
      }
      precondition(CGImageDestinationFinalize(gif))
    }
    try json(times, "motions.json")
  }
}
