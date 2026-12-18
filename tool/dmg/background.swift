// Draws the DMG window background in the app icon's indigo-violet colors,
// with an arrow from the app to the Applications link.
// Coordinates are Finder points (top-left origin) and must match the icon
// positions in tool/release_macos.sh.
// Usage: swift tool/dmg/background.swift <out.png> <scale>
import AppKit

let args = CommandLine.arguments
guard args.count == 3, let scale = Double(args[2]) else {
  fatalError("usage: background.swift <out.png> <scale>")
}
let width = 660.0, height = 400.0
let appIcon = CGPoint(x: 165, y: 180), appsIcon = CGPoint(x: 495, y: 180)

func rgb(_ hex: Int, _ alpha: Double = 1) -> CGColor {
  CGColor(
    srgbRed: Double((hex >> 16) & 0xFF) / 255,
    green: Double((hex >> 8) & 0xFF) / 255,
    blue: Double(hex & 0xFF) / 255, alpha: alpha)
}

let space = CGColorSpace(name: CGColorSpace.sRGB)!
guard let ctx = CGContext(
  data: nil, width: Int(width * scale), height: Int(height * scale),
  bitsPerComponent: 8, bytesPerRow: 0, space: space,
  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
else { fatalError("cannot create bitmap context") }
ctx.scaleBy(x: scale, y: scale)
ctx.translateBy(x: 0, y: height)
ctx.scaleBy(x: 1, y: -1)
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)

func gradient(_ colors: [CGColor]) -> CGGradient {
  CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
}

// Light base, so Finder's dark icon labels stay readable.
ctx.drawLinearGradient(
  gradient([rgb(0xFAFAFF), rgb(0xEEEDFF)]),
  start: .zero, end: CGPoint(x: 0, y: height), options: [])

// Soft glows of the icon colors in the corners.
for (center, radius, color) in [
  (CGPoint(x: 40, y: 20), 260.0, 0x5468FF),
  (CGPoint(x: 640, y: 390), 280.0, 0x8B5CF6),
  (CGPoint(x: 600, y: 10), 150.0, 0xEC4899),
] {
  ctx.drawRadialGradient(
    gradient([rgb(color, 0.32), rgb(color, 0)]),
    startCenter: center, startRadius: 0, endCenter: center,
    endRadius: radius, options: [])
}

// Curved arrow between the icons, filled with the icon gradient.
let start = CGPoint(x: appIcon.x + 88, y: appIcon.y)
let tip = CGPoint(x: appsIcon.x - 88, y: appIcon.y)
let control = CGPoint(x: (start.x + tip.x) / 2, y: appIcon.y - 46)
let (dx, dy) = (tip.x - control.x, tip.y - control.y)
let length = (dx * dx + dy * dy).squareRoot()
let dir = CGPoint(x: dx / length, y: dy / length)
let normal = CGPoint(x: -dir.y, y: dir.x)
let headLength = 28.0, headWidth = 20.0
let base = CGPoint(x: tip.x - dir.x * headLength, y: tip.y - dir.y * headLength)

let shaft = CGMutablePath()
shaft.move(to: start)
shaft.addQuadCurve(
  to: CGPoint(x: base.x + dir.x * 4, y: base.y + dir.y * 4), control: control)
let head = CGMutablePath()
head.addLines(between: [
  tip,
  CGPoint(x: base.x + normal.x * headWidth, y: base.y + normal.y * headWidth),
  CGPoint(x: base.x - normal.x * headWidth, y: base.y - normal.y * headWidth),
])
head.closeSubpath()

let arrowGradient = gradient([rgb(0x5468FF), rgb(0x8B5CF6)])
ctx.setShadow(
  offset: CGSize(width: 0, height: 3), blur: 8, color: rgb(0x4338CA, 0.35))
ctx.beginTransparencyLayer(auxiliaryInfo: nil)
for path in [
  shaft.copy(strokingWithWidth: 10, lineCap: .round, lineJoin: .round,
             miterLimit: 10),
  head as CGPath,
] {
  ctx.saveGState()
  ctx.addPath(path)
  ctx.clip()
  ctx.drawLinearGradient(
    arrowGradient, start: CGPoint(x: start.x, y: 0),
    end: CGPoint(x: tip.x, y: 0), options: [])
  ctx.restoreGState()
}
ctx.endTransparencyLayer()
ctx.setShadow(offset: .zero, blur: 0, color: nil)

// Hint below the icon labels.
let hint = NSAttributedString(
  string: "Drag the app to Applications to install it",
  attributes: [
    .font: NSFont.systemFont(ofSize: 14, weight: .medium),
    .foregroundColor: NSColor(cgColor: rgb(0x4C4F7D))!,
  ])
let hintSize = hint.size()
hint.draw(at: CGPoint(x: (width - hintSize.width) / 2, y: 318))

guard let image = ctx.makeImage(),
  let png = NSBitmapImageRep(cgImage: image)
    .representation(using: .png, properties: [:])
else { fatalError("cannot encode PNG") }
try png.write(to: URL(fileURLWithPath: args[1]))
