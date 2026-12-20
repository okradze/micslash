import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct Glyph {
    var capsule: CGRect
    var yokeCenter: CGPoint
    var yokeRadius: CGFloat
    var armTop: CGFloat
    var stemBottom: CGFloat
    var baseHalfWidth: CGFloat
    var strokeWidth: CGFloat
    var slashStart: CGPoint
    var slashEnd: CGPoint
    var slashWidth: CGFloat
    var slashGap: CGFloat

    static let regular = Glyph(
        capsule: CGRect(x: 414, y: 222, width: 196, height: 326), yokeCenter: CGPoint(x: 512, y: 466),
        yokeRadius: 164, armTop: 372, stemBottom: 762, baseHalfWidth: 104, strokeWidth: 36,
        slashStart: CGPoint(x: 318, y: 288), slashEnd: CGPoint(x: 706, y: 676), slashWidth: 36,
        slashGap: 17)

    // Drawn on the 16 px grid (64 units per pixel) so strokes land on whole pixels.
    static let tiny = Glyph(
        capsule: CGRect(x: 384, y: 128, width: 320, height: 448), yokeCenter: CGPoint(x: 544, y: 416),
        yokeRadius: 256, armTop: 352, stemBottom: 864, baseHalfWidth: 128, strokeWidth: 64,
        slashStart: CGPoint(x: 276, y: 244), slashEnd: CGPoint(x: 812, y: 780), slashWidth: 80,
        slashGap: 40)
}

struct Style {
    var tileInset: CGFloat
    var glyph: Glyph
    var glyphScale: CGFloat = 1
    var showsShadow = false

    static func forPixels(_ pixels: Int) -> Style {
        var glyph = Glyph.regular
        switch pixels {
        case ...16:
            return Style(tileInset: 64, glyph: .tiny)
        case ...32:
            (glyph.strokeWidth, glyph.slashWidth, glyph.slashGap) = (50, 52, 24)
            return Style(tileInset: 64, glyph: glyph, glyphScale: 1.14)
        case ...64:
            (glyph.strokeWidth, glyph.slashWidth, glyph.slashGap) = (42, 44, 20)
            return Style(tileInset: 96, glyph: glyph, glyphScale: 1.06)
        default:
            return Style(tileInset: 100, glyph: glyph, showsShadow: true)
        }
    }
}

let canvas: CGFloat = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!

// Shadow metrics ignore the CTM and use bitmap space, where positive offsets point up.
func setShadow(_ context: CGContext, drop: CGFloat, blur: CGFloat, color shadow: CGColor) {
    let scale = context.ctm.a
    context.setShadow(offset: CGSize(width: 0, height: -drop * scale), blur: blur * scale, color: shadow)
}

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    let red = CGFloat((hex >> 16) & 0xFF) / 255
    let green = CGFloat((hex >> 8) & 0xFF) / 255
    let blue = CGFloat(hex & 0xFF) / 255
    return CGColor(colorSpace: space, components: [red, green, blue, alpha])!
}

func gradient(_ colors: [CGColor], _ locations: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: space, colors: colors as CFArray, locations: locations)!
}

// Bezier offsets of Apple's continuous corner, in multiples of the corner radius.
func squircle(in rect: CGRect, radius: CGFloat) -> CGPath {
    let corner: [(CGFloat, CGFloat)] = [
        (1.52866471, 0), (1.08849323, 0), (0.86840689, 0), (0.66993427, 0.06549600),
        (0.36745339, 0.17952723), (0.17952723, 0.36745339), (0.06549600, 0.66993427),
        (0, 0.86840689), (0, 1.08849323), (0, 1.52866471),
    ]
    let half = rect.width / 2
    let path = CGMutablePath()
    for quarter in 0..<4 {
        let rotation = CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .rotated(by: CGFloat(quarter) * .pi / 2)
        let points = corner.map {
            CGPoint(x: half - $0.0 * radius, y: -half + $0.1 * radius).applying(rotation)
        }
        if quarter == 0 { path.move(to: points[0]) } else { path.addLine(to: points[0]) }
        for index in stride(from: 1, to: points.count, by: 3) {
            path.addCurve(to: points[index + 2], control1: points[index], control2: points[index + 1])
        }
    }
    path.closeSubpath()
    return path
}

struct Palette {
    var tileTop: CGColor
    var tileBottom: CGColor
    var edge: CGColor?
    var glyph: CGColor
    var slash: CGColor
    var solid = false
    var cutout = false
    var hudOutline = false

    private static func violet(_ top: UInt32, _ bottom: UInt32) -> Palette {
        Palette(
            tileTop: color(top), tileBottom: color(bottom), edge: color(0xFFFFFF, 0.22),
            glyph: color(0xFFFFFF), slash: color(0xFFFFFF), hudOutline: true)
    }

    private static func solidPalette(_ name: String) -> Palette {
        let silver = name == "silver"
        let top = silver ? 0xFFFFFF : (name == "coral" ? 0xFF6959 : 0x8581FF)
        let bottom = silver ? 0xDADCE3 : (name == "coral" ? 0xDD1944 : 0x4431CC)

        return Palette(
            tileTop: color(UInt32(top)), tileBottom: color(UInt32(bottom)),
            edge: silver ? color(0x000000, 0.12) : color(0xFFFFFF, 0.22),
            glyph: color(silver ? 0x252529 : 0xFFFFFF), slash: color(0xFF373F),
            solid: true, cutout: !silver)
    }

    static func named(_ name: String) -> Palette? {
        switch name {
        case "iris": violet(0xA58AFF, 0x7651DE)
        case "violet": violet(0x8581FF, 0x4431CC)
        case "plum": violet(0x8849EA, 0x45108D)
        case "coral", "indigo", "silver":
            solidPalette(name)
        case "light":
            Palette(
                tileTop: color(0xFFFFFF), tileBottom: color(0xE6E6EA), edge: color(0x000000, 0.12),
                glyph: color(0x1C1C1E), slash: color(0xFF3B30))
        case "dark":
            Palette(
                tileTop: color(0x3A3A3E), tileBottom: color(0x18181A), edge: color(0xFFFFFF, 0.08),
                glyph: color(0xFFFFFF), slash: color(0xFF3B30))
        case "red":
            Palette(
                tileTop: color(0xFF5247), tileBottom: color(0xE5261C), edge: nil, glyph: color(0xFFFFFF),
                slash: color(0xFFFFFF))
        default:
            nil
        }
    }
}

func drawTile(_ context: CGContext, style: Style, palette: Palette) {
    let tile = CGRect(x: 0, y: 0, width: canvas, height: canvas).insetBy(
        dx: style.tileInset, dy: style.tileInset)
    let shape = squircle(in: tile, radius: tile.width * 0.225)
    context.saveGState()
    if style.showsShadow {
        setShadow(context, drop: 10, blur: 20, color: color(0x000000, 0.28))
    }
    context.addPath(shape)
    context.setFillColor(palette.tileBottom)
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(shape)
    context.clip()
    context.drawLinearGradient(
        gradient([palette.tileTop, palette.tileBottom], [0, 1]),
        start: CGPoint(x: 512, y: tile.minY), end: CGPoint(x: 512, y: tile.maxY), options: [])
    context.restoreGState()

    if let edge = palette.edge {
        let width = 1 / context.ctm.a
        context.addPath(squircle(in: tile.insetBy(dx: width / 2, dy: width / 2), radius: tile.width * 0.225))
        context.setLineWidth(width)
        context.setStrokeColor(edge)
        context.strokePath()
    }
}

func yokePath(_ glyph: Glyph) -> CGPath {
    let center = glyph.yokeCenter
    let radius = glyph.yokeRadius
    let yoke = CGMutablePath()
    yoke.move(to: CGPoint(x: center.x - radius, y: glyph.armTop))
    yoke.addLine(to: CGPoint(x: center.x - radius, y: center.y))
    yoke.addArc(center: center, radius: radius, startAngle: .pi, endAngle: 0, clockwise: true)
    yoke.addLine(to: CGPoint(x: center.x + radius, y: glyph.armTop))
    yoke.move(to: CGPoint(x: center.x, y: center.y + radius))
    yoke.addLine(to: CGPoint(x: center.x, y: glyph.stemBottom))
    yoke.move(to: CGPoint(x: center.x - glyph.baseHalfWidth, y: glyph.stemBottom))
    yoke.addLine(to: CGPoint(x: center.x + glyph.baseHalfWidth, y: glyph.stemBottom))
    return yoke.copy(
        strokingWithWidth: glyph.strokeWidth, lineCap: .round, lineJoin: .round, miterLimit: 10)
}

func strokeSlash(_ context: CGContext, _ glyph: Glyph, width: CGFloat) {
    context.setLineCap(.round)
    context.setLineWidth(width)
    context.move(to: glyph.slashStart)
    context.addLine(to: glyph.slashEnd)
    context.strokePath()
}

func drawGlyph(_ context: CGContext, _ glyph: Glyph, palette: Palette) {
    let inset = glyph.strokeWidth / 2
    let capsule = glyph.capsule.insetBy(dx: inset, dy: inset)
    let radius = capsule.width / 2
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    context.addPath(
        CGPath(roundedRect: capsule, cornerWidth: radius, cornerHeight: radius, transform: nil))
    context.setStrokeColor(palette.glyph)
    context.setLineWidth(glyph.strokeWidth)
    context.strokePath()
    context.addPath(yokePath(glyph))
    context.setFillColor(palette.glyph)
    context.fillPath()
    context.setBlendMode(.clear)
    strokeSlash(context, glyph, width: glyph.slashWidth + 2 * glyph.slashGap)
    context.endTransparencyLayer()

    context.setBlendMode(.normal)
    context.setStrokeColor(palette.slash)
    strokeSlash(context, glyph, width: glyph.slashWidth)
}

func drawSolidGlyph(_ context: CGContext, pixels: Int, palette: Palette) {
    let small = pixels <= 32
    let width: CGFloat = small ? 76 : 62
    let glyph = Glyph(
        capsule: CGRect(x: 391, y: 212, width: 242, height: 371),
        yokeCenter: CGPoint(x: 512, y: 462), yokeRadius: small ? 214 : 199,
        armTop: 414, stemBottom: 782, baseHalfWidth: 97, strokeWidth: width,
        slashStart: CGPoint(x: 281, y: 213), slashEnd: CGPoint(x: 743, y: 675),
        slashWidth: small ? 76 : 60, slashGap: small ? 25 : 19)

    context.saveGState()
    if !small {
        setShadow(context, drop: 9, blur: 15, color: color(0x22051C, 0.16))
    }
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    context.setFillColor(palette.glyph)
    let radius = glyph.capsule.width / 2
    context.addPath(
        CGPath(roundedRect: glyph.capsule, cornerWidth: radius, cornerHeight: radius, transform: nil))
    context.fillPath()
    context.addPath(yokePath(glyph))
    context.fillPath()
    context.setBlendMode(.clear)
    let gap: CGFloat = palette.cutout ? 0 : glyph.slashGap
    strokeSlash(context, glyph, width: glyph.slashWidth + 2 * gap)
    context.endTransparencyLayer()
    context.restoreGState()

    if !palette.cutout {
        context.setStrokeColor(palette.slash)
        strokeSlash(context, glyph, width: glyph.slashWidth)
    }
}

func render(pixels: Int, palette: Palette) -> CGImage {
    let context = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let scale = CGFloat(pixels) / canvas
    context.translateBy(x: 0, y: CGFloat(pixels))
    context.scaleBy(x: scale, y: -scale)
    let style = Style.forPixels(pixels)
    drawTile(context, style: style, palette: palette)
    context.translateBy(x: 512, y: 494)
    context.scaleBy(x: style.glyphScale, y: style.glyphScale)
    context.translateBy(x: -512, y: -494)
    if palette.hudOutline {
        let scale: CGFloat = pixels == 16 ? 9.8 : 8.5
        let weight: CGFloat = pixels == 16 ? 6.4 : (pixels <= 32 ? 5.2 : 3.6)
        context.translateBy(x: 512, y: 505)
        context.scaleBy(x: scale, y: -scale)
        context.translateBy(x: -36, y: -36)
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        MicrophoneGlyph.draw(in: context, muted: true, color: palette.glyph, weight: weight)
        context.endTransparencyLayer()
    } else if palette.solid {
        drawSolidGlyph(context, pixels: pixels, palette: palette)
    } else {
        drawGlyph(context, style.glyph, palette: palette)
    }
    return context.makeImage()!
}

let arguments = CommandLine.arguments
guard arguments.count == 3, let palette = Palette.named(arguments[1]) else {
    FileHandle.standardError.write(
        Data("Usage: AppIcon light|dark|red|coral|silver|indigo|iris|violet|plum output-directory\n".utf8))
    exit(2)
}
let output = URL(fileURLWithPath: arguments[2], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

func chunk(_ tag: String, _ payload: Data) -> Data {
    let size = UInt32(payload.count + 8).bigEndian
    return Data(tag.utf8) + withUnsafeBytes(of: size) { Data($0) } + payload
}

let sizes = [
    (16, "icp4", "ic11"), (32, "icp5", "ic12"), (128, "ic07", "ic13"),
    (256, "ic08", "ic14"), (512, "ic09", "ic10"),
]
var entries = Data()
for (points, standard, retina) in sizes {
    for (scale, tag) in [(1, standard), (2, retina)] {
        let image = render(pixels: points * scale, palette: palette)
        let png = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(png, UTType.png.identifier as CFString, 1, nil)
        else { fatalError("Cannot encode \(tag)") }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { fatalError("Cannot write \(tag)") }
        entries.append(chunk(tag, png as Data))
        if tag == "ic14" { try (png as Data).write(to: output.appendingPathComponent("icon.png")) }
    }
}
let icon = chunk("icns", entries)
guard let source = CGImageSourceCreateWithData(icon as CFData, nil),
    CGImageSourceGetCount(source) == sizes.count * 2,
    (0..<CGImageSourceGetCount(source)).allSatisfy({ CGImageSourceCreateImageAtIndex(source, $0, nil) != nil }
    )
else { fatalError("Could not decode every icon size") }
try icon.write(to: output.appendingPathComponent("AppIcon.icns"))
