import CoreGraphics
import Foundation

/// The bundled example is drawn from geometry, so a checkout needs no artwork files.
enum Sprout {
  static func frame(_ motion: Motion, _ column: Int) -> CGImage {
    let art = Drawing()
    return art.paint(motion, column)
  }

  private struct Drawing {
    let g = CGContext(
      data: nil, width: 192, height: 208, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let ink = 0x19334A, cream = 0xFFFAE8, leaf = 0x80D777, mint = 0x31B39E
    let white = 0xFFFFFF, blush = 0xFF9C89, sun = 0xFFC14A

    func color(_ n: Int) -> CGColor {
      CGColor(
        red: CGFloat((n >> 16) & 255) / 255, green: CGFloat((n >> 8) & 255) / 255,
        blue: CGFloat(n & 255) / 255, alpha: 1)
    }
    func draw(_ shape: CGPath, _ fill: Int?, _ width: CGFloat = 4, _ stroke: Int? = nil) {
      g.addPath(shape)
      if let fill { g.setFillColor(color(fill)) }
      g.setLineWidth(max(width, 0.1))
      g.setStrokeColor(color(stroke ?? ink))
      g.drawPath(using: fill == nil ? .stroke : (width == 0 ? .fill : .fillStroke))
    }
    func oval(
      _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ fill: Int, _ w: CGFloat = 4
    ) {
      draw(
        CGPath(
          ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry), transform: nil),
        fill, w)
    }
    func box(
      _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ fill: Int,
      _ edge: CGFloat = 4
    ) {
      draw(
        CGPath(
          roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r,
          transform: nil), fill, edge)
    }
    func line(_ points: [CGFloat], _ width: CGFloat = 4, _ tone: Int? = nil) {
      let path = CGMutablePath()
      path.move(to: CGPoint(x: points[0], y: points[1]))
      for i in stride(from: 2, to: points.count, by: 2) {
        path.addLine(to: CGPoint(x: points[i], y: points[i + 1]))
      }
      draw(path, nil, width, tone)
    }
    func arc(_ x: CGFloat, _ y: CGFloat, _ dx: CGFloat, _ dy: CGFloat, _ w: CGFloat = 4) {
      let path = CGMutablePath()
      path.move(to: CGPoint(x: x - dx, y: y))
      path.addQuadCurve(to: CGPoint(x: x + dx, y: y), control: CGPoint(x: x, y: y + dy))
      draw(path, nil, w)
    }
    func at(_ x: CGFloat, _ y: CGFloat, _ angle: CGFloat = 0, _ body: () -> Void) {
      g.saveGState()
      g.translateBy(x: x, y: y)
      g.rotate(by: angle)
      body()
      g.restoreGState()
    }

    func leaves(_ sway: CGFloat) {
      at(0, 59, sway) {
        line([0, 1, 0, -23], 5)
        for direction: CGFloat in [-1, 1] {
          g.saveGState()
          g.scaleBy(x: direction, y: 1)
          if direction < 0 {
            g.rotate(by: -0.2)
            g.scaleBy(x: 0.85, y: 0.8)
          }
          let l = CGMutablePath()
          l.move(to: .init(x: 0, y: -14))
          l.addCurve(
            to: .init(x: 37, y: -32), control1: .init(x: 0, y: -30), control2: .init(x: 17, y: -42))
          l.addCurve(
            to: .init(x: 0, y: -14), control1: .init(x: 32, y: -13), control2: .init(x: 18, y: -6))
          draw(l, direction < 0 ? mint : leaf)
          line([1, -14, 19, -25], 2.5)
          g.restoreGState()
        }
      }
    }
    func lens(_ x: CGFloat, _ y: CGFloat) {
      at(x, y, 0.60) {
        box(-6, 19, 12, 36, 5, sun)
        oval(0, 0, 26, 26, 0x58C8ED)
        oval(0, 0, 19, 19, 0xD5F6FF, 3)
        oval(-4, 1, 7, 10, ink, 0)
        oval(-6, -3, 2.6, 3, white, 0)
        line([6, -13, 12, -7], 4, white)
      }
    }

    func paint(_ action: Motion, _ i: Int) -> CGImage {
      g.translateBy(x: 96, y: 208)
      g.scaleBy(x: 1, y: -1)
      g.setLineJoin(.round)
      g.setLineCap(.round)
      let phase = i % 4
      let swing: CGFloat = [0, 1, 0, -1][phase]
      let lift: CGFloat = [0, 1, 2, 1][phase]
      let step: CGFloat = [1, 0.2, -1, -0.2][phase]
      let run = action.walking
      let nap = action == .nap
      let jump: CGFloat = action == .jump ? [0, 8, 12, 5][phase] : 0
      let heading = CGFloat(Motion.directions.firstIndex(of: action) ?? 0) * .pi / 4
      let dx: CGFloat = run ? sin(heading) : 0
      let back = run && cos(heading) > 0.5
      let gaze = CGFloat(i + (action == .gazeB ? 8 : 0)) * .pi / 8
      let lookX: CGFloat = action.isGaze ? sin(gaze) : 0
      let lookY: CGFloat = action.isGaze ? -cos(gaze) : 0
      let forward: CGFloat = run ? -cos(heading) : 0
      let bounce: CGFloat = run ? [0, 6, 0, 8][phase] : lift
      let bob = (nap ? 11 + lift * 2 : -bounce) - jump
      g.saveGState()
      g.setAlpha(0.15)
      oval(0, 193, 50 - jump, 7, ink, 0)
      g.restoreGState()
      for d: CGFloat in [-1, 1] {
        let stride = run ? 13 * step * d : 0
        let footY = 182 - jump - (run ? max(0, stride) : 0) + stride * forward * 0.30
        at(25 * d + stride * dx, footY, run ? d * step * 0.4 : d * jump * 0.02) {
          oval(0, 0, 17, 11, sun)
        }
      }
      at(0, bob) {
        if run { g.rotate(by: -0.052 * dx) }
        box(-44, 109, 88, nap ? 57 : 72, 30, cream)
        if run {
          // Two loose scarf ends trail the motion.
          line([-18 * dx, 141, -52 * dx, 149, -68 * dx, 141 + swing * 7], 14)
          line([-18 * dx, 141, -52 * dx, 149, -68 * dx, 141 + swing * 7], 7, mint)
        }
        box(-49, 126, 98, 28, 13, mint)
        if !back { oval(18 * dx + 4 * lookX, 151, 8, 8, sun, 3) }
        let tilt: CGFloat = nap ? 0.15 + 0.035 * swing : (action == .thinking ? -0.075 : 0)
        at(7 * lookX + 7 * dx, 99 + 6 * lookY, tilt + 0.12 * lookX + 0.14 * dx) {
          g.translateBy(x: 0, y: -99)
          leaves(action.isGaze ? 0.22 * lookX : 0.09 * step - dx * 0.22)
          box(-62, 50, 124, 94, 45, cream, 5)
          if back {
            arc(-21 * dx, 68, 14, -6, 3)
            if abs(dx) > 0.5 { oval(74 * dx, 106, 5, 5, blush, 0) }
            return
          }
          let eyeX: CGFloat = action.isGaze ? 17 * lookX : dx * 22
          let eyeY: CGFloat =
            action.isGaze ? 13 * lookY
            : (action == .reading || action == .coding ? 5 : (nap ? 9 : 6 * forward))
          at(eyeX, eyeY) {
            let turn = abs(eyeX) / 22
            g.scaleBy(x: 1 - turn * 0.23, y: 1 - abs(lookY) * 0.08)
            for d: CGFloat in [-1, 1] {
              let x = d * 24
              oval(d * 36, 114, 9, 5, blush, 0)
              if nap || (action == .idle && phase == 1) {
                arc(x, 102, 8, 7)
              } else if [.wave, .jump, .review].contains(action) {
                arc(x, 103, 8, -15)
              } else {
                oval(x, 101, 6.5, 10, ink, 0)
                oval(x - 1.5 + 2 * lookX, 97 + 2 * lookY, 2.6, 3, white, 0)
                if action == .failed {
                  line([x - 8 * d, 85, x + 5 * d, 89], 3)
                  oval(x, 115 + lift * 4, 3, 5, 0x4FBBEF, 0)
                }
              }
            }
            if nap || action == .waiting {
              oval(0, 116, 4, 3 + lift, ink, 0)
            } else {
              arc(0, 115, 7, action == .failed ? -9 : 9)
            }
          }
        }
        if back { return }
        switch action {
        case .reading:
          at(0, 149 - lift, 0.035 * step) {
            for d: CGFloat in [-1, 1] {
              at(21 * d, 0, -d * 0.17) {
                box(-22, -19, 44, 43, 5, 0x59B8EC)
                box(-18, -22, 36, 35, 3, white, 2.5)
                for y: CGFloat in [-13, -6, 1] { line([-11, y, 10, y], 2, 0x7699B4) }
              }
              oval(43 * d, 7, 9, 11, cream, 3)
            }
          }
        case .coding:
          for d: CGFloat in [-1, 1] { oval(41 * d, 140 + d * step * 6, 12, 10, cream) }
          box(-39, 130, 78, 43, 6, 0x9588DA)
          line([-9, 144, -17, 151, -9, 158], 4, white)
          line([9, 144, 17, 151, 9, 158], 4, white)
          line([-3, 158, 3, 144], 3, white)
          box(-46, 170, 92, 8, 4, 0xDAD6FC, 3)
          oval(33, 137, 2.5, 2.5, phase % 2 == 0 ? sun : mint, 0)
        case .searching:
          let x: CGFloat = 24 + swing * 6
          lens(x, 101 + step * 3)
          oval(x - 24, 140 + step * 3, 11, 10, cream)
        case .review:
          at(0, 151 - lift * 2, 0.055 * swing) {
            box(-24, -23, 48, 50, 6, white)
            line([-12, 1, -3, 10, 13, -9], 6, 0x169A79)
            for d: CGFloat in [-1, 1] { oval(d * 25, 10, 9, 10, cream, 3) }
          }
        case .wave:
          oval(-41, 151, 12, 12, cream)
          at(42, 140, -0.6 + swing * 0.42) {
            line([0, 0, 29, -9], 18)
            line([0, 0, 29, -9], 10, cream)
            oval(29, -9, 11, 13, cream)
          }
        case .jump:
          for d: CGFloat in [-1, 1] { oval(56 * d, 123 - jump, 11, 13, cream) }
        case .thinking:
          oval(22, 139 + step * 3, 12, 12, cream)
          for n in 0..<3 {
            oval(41 + CGFloat(n) * 13, 55 - CGFloat(n) * 9, 4, 4, n == phase ? sun : white, 2.5)
          }
        case .nap:
          for d: CGFloat in [-1, 1] { oval(d * 22, 150, 14, 9, cream, 3) }
          at(49 + 3 * swing, 50 - 4 * lift, -0.12) {
            line([0, 0, 13, 0, 0, 13, 14, 13], 4)
            line([17, -17, 31, -17, 17, -3, 32, -3], 4)
          }
        default:
          for d: CGFloat in [-1, 1] {
            let reach: CGFloat = run ? d * step * 13 : 0
            let handX: CGFloat = action == .waiting ? 12 : (action == .failed ? 22 : 43)
            oval(d * handX + reach, 152 + lift + reach * 0.6, 11, 11, cream)
          }
        }
      }
      return g.makeImage()!
    }
  }
}
