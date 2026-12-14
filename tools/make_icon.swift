// Renders the Android launcher lotus as transparent layers for the Liquid Glass icon (AppIcon.icon).
// iOS 26+ renders them as glass with dark, clear and tinted variants; the build also flattens
// the icon for older iOS. The saffron background is the icon's fill, set in icon.json.
// Usage: swift tools/make_icon.swift OmChanter/AppIcon.icon/Assets
import AppKit

let size = 1024
let layerDir = CommandLine.arguments[1]

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func canvas() -> CGContext {
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Android shows the middle 72 of the 108-unit canvas; map that window to the full icon, y down.
    let s = CGFloat(size) / 72
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: s, y: -s)
    ctx.translateBy(x: -18, y: -18)
    return ctx
}

func save(_ ctx: CGContext, _ path: String) {
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

func fill(_ ctx: CGContext, _ build: (CGMutablePath) -> Void) {
    let p = CGMutablePath(); build(p); p.closeSubpath()
    ctx.addPath(p); ctx.setFillColor(rgb(0xFFF4E6)); ctx.fillPath()
}

func drawSun(_ ctx: CGContext) {
    fill(ctx) { $0.addEllipse(in: CGRect(x: 45, y: 21, width: 18, height: 18)) }
}

/// Drawn solid; the glass material does the shading the Android icon did with petal opacity.
func drawLotus(_ ctx: CGContext) {
    func petal(_ c1: CGPoint, _ c2: CGPoint, _ end: CGPoint, _ c3: CGPoint, _ c4: CGPoint) {
        fill(ctx) { p in
            p.move(to: CGPoint(x: 54, y: 72))
            p.addCurve(to: end, control1: c1, control2: c2)
            p.addCurve(to: CGPoint(x: 54, y: 72), control1: c3, control2: c4)
        }
    }
    fill(ctx) { p in
        p.move(to: CGPoint(x: 54, y: 42))
        p.addCurve(to: CGPoint(x: 54, y: 72), control1: CGPoint(x: 60, y: 50), control2: CGPoint(x: 62, y: 60))
        p.addCurve(to: CGPoint(x: 54, y: 42), control1: CGPoint(x: 46, y: 60), control2: CGPoint(x: 48, y: 50))
    }
    petal(CGPoint(x: 50, y: 60), CGPoint(x: 42, y: 52), CGPoint(x: 33, y: 50), CGPoint(x: 33, y: 60), CGPoint(x: 40, y: 70))
    petal(CGPoint(x: 58, y: 60), CGPoint(x: 66, y: 52), CGPoint(x: 75, y: 50), CGPoint(x: 75, y: 60), CGPoint(x: 68, y: 70))
    petal(CGPoint(x: 44, y: 66), CGPoint(x: 34, y: 64), CGPoint(x: 26, y: 66), CGPoint(x: 30, y: 72), CGPoint(x: 40, y: 76))
    petal(CGPoint(x: 64, y: 66), CGPoint(x: 74, y: 64), CGPoint(x: 82, y: 66), CGPoint(x: 78, y: 72), CGPoint(x: 68, y: 76))
    fill(ctx) { $0.addRect(CGRect(x: 36, y: 77, width: 36, height: 2.5)) }
}

let sun = canvas()
drawSun(sun)
save(sun, "\(layerDir)/sun.png")

let lotus = canvas()
drawLotus(lotus)
save(lotus, "\(layerDir)/lotus.png")
