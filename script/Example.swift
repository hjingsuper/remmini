import AppKit
import ImageIO
import UniformTypeIdentifiers

/// Export the same procedural example used by a fresh launch. No user files are read.
@main enum Example {
  static func raster(_ w: Int, _ h: Int) -> CGContext {
    CGContext(
      data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  }
  static func write(_ image: CGImage, _ url: URL) {
    let output = CGImageDestinationCreateWithURL(
      url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(output, image, nil)
    precondition(CGImageDestinationFinalize(output))
  }

  static func main() {
    let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    let sheet = raster(1536, 3536)
    let extras = raster(768, 832)
    for motion in Motion.allCases {
      let isExtra = motion.rawValue >= Motion.reading.rawValue
      let y = (isExtra ? 20 : 16) - motion.rawValue
      for col in 0..<(motion.isGaze ? 8 : 4) {
        (isExtra ? extras : sheet).draw(
          Sprout.frame(motion, col),
          in: CGRect(x: col * 192, y: y * 208, width: 192, height: 208))
      }
    }
    sheet.draw(Sprout.frame(.idle, 0), in: CGRect(x: 6 * 192, y: 16 * 208, width: 192, height: 208))
    write(sheet.makeImage()!, folder.appendingPathComponent("spritesheet.png"))
    write(extras.makeImage()!, folder.appendingPathComponent("activities.png"))
    if CommandLine.arguments.contains("--preview") {
      preview(folder.appendingPathComponent("sprout.gif"))
    }
  }
  static func preview(_ url: URL) {
    let frames = 24
    let out = CGImageDestinationCreateWithURL(
      url as CFURL, UTType.gif.identifier as CFString, frames, nil)!
    CGImageDestinationSetProperties(
      out, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    let actions: [Motion] = [.searching, .reading, .coding, .nap]
    let names = ["Search", "Read", "Code", "Nap"]
    for i in 0..<frames {
      autoreleasepool {
        let ctx = raster(1024, 284)
        ctx.setFillColor(CGColor(red: 0.96, green: 0.975, blue: 0.96, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 1024, height: 284))
        for (j, action) in actions.enumerated() {
          let x = j * 256
          if j > 0 {
            ctx.setFillColor(CGColor(red: 0.85, green: 0.89, blue: 0.88, alpha: 1))
            ctx.fill(CGRect(x: x - 1, y: 32, width: 2, height: 220))
          }
          let loops = [2, 2, 3, 1][j]
          let seconds =
            Double(action.timing.reduce(0, +)) / 1000 * Double(loops * i) / Double(frames)
          let tile = Sprout.frame(action, action.frame(at: seconds))
          ctx.draw(tile, in: CGRect(x: x + 32, y: 60, width: 192, height: 208))
          NSGraphicsContext.saveGraphicsState()
          NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
          let caption = NSAttributedString(
            string: names[j],
            attributes: [
              .font: NSFont.monospacedSystemFont(ofSize: 24, weight: .medium),
              .foregroundColor: NSColor(srgbRed: 0.13, green: 0.26, blue: 0.32, alpha: 1),
            ])
          caption.draw(at: CGPoint(x: CGFloat(x + 128) - caption.size().width / 2, y: 21))
          NSGraphicsContext.restoreGraphicsState()
        }
        CGImageDestinationAddImage(
          out, ctx.makeImage()!,
          [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.16]] as CFDictionary)
      }
    }
    precondition(CGImageDestinationFinalize(out))
  }
}
