import AppKit

@MainActor
enum StatusIcon {
    static func hud(_ state: MuteState) -> NSImage? {
        let image: NSImage?
        switch state {
        case .live, .muted:
            image = NSImage(size: NSSize(width: 72, height: 72), flipped: false) { @Sendable _ in
                drawHUDMicrophone(muted: state == .muted)
                return true
            }
        case .partial, .unavailable:
            let name = state == .partial ? "exclamationmark.triangle" : "questionmark.circle"
            image = NSImage(systemSymbolName: name, accessibilityDescription: state.microphoneStatus)?
                .withSymbolConfiguration(.init(pointSize: 54, weight: .regular))
        }
        image?.accessibilityDescription = state.microphoneStatus
        image?.isTemplate = true
        return image
    }

    private nonisolated static func drawHUDMicrophone(muted: Bool) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }

        context.saveGState()
        defer { context.restoreGState() }

        context.setLineCap(.round)
        context.setLineWidth(3.6)
        context.setStrokeColor(NSColor.black.cgColor)

        context.addPath(
            CGPath(
                roundedRect: CGRect(x: 25, y: 29, width: 22, height: 40),
                cornerWidth: 11, cornerHeight: 11, transform: nil))

        context.move(to: CGPoint(x: 14, y: 40))
        context.addArc(
            center: CGPoint(x: 36, y: 40), radius: 22,
            startAngle: .pi, endAngle: 2 * .pi, clockwise: false)
        context.move(to: CGPoint(x: 36, y: 18))
        context.addLine(to: CGPoint(x: 36, y: 3))
        context.move(to: CGPoint(x: 25, y: 3))
        context.addLine(to: CGPoint(x: 47, y: 3))
        context.strokePath()

        guard muted else { return }

        let slash = [CGPoint(x: 12, y: 63), CGPoint(x: 60, y: 15)]
        context.setBlendMode(.clear)
        context.setLineWidth(10)
        context.strokeLineSegments(between: slash)

        context.setBlendMode(.normal)
        context.setLineWidth(3.6)
        context.strokeLineSegments(between: slash)
    }

    static func menuBar(_ state: MuteState) -> NSImage {
        let size = NSSize(width: 18, height: 20)

        let image = NSImage(size: size, flipped: false) { @Sendable rect in
            IconArtist(state: state, rect: rect).draw()
            return true
        }
        // Colored states resolve their colors per appearance inside the drawing handler.
        image.isTemplate = state == .live || state == .unavailable
        image.accessibilityDescription = state.microphoneStatus
        return image
    }
}

private struct IconArtist {
    let state: MuteState
    let rect: NSRect

    private var unit: CGFloat { rect.width / 18 }

    private var isDark: Bool {
        NSAppearance.currentDrawing().bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    }

    func draw() {
        guard let context = NSGraphicsContext.current?.cgContext else { return }

        context.beginTransparencyLayer(auxiliaryInfo: nil)
        defer { context.endTransparencyLayer() }

        switch state {
        case .live:
            drawMicrophone(color: .black)
        case .muted:
            drawMicrophone(color: .labelColor)
            drawSlash(in: context)
        case .partial:
            drawMicrophone(color: .labelColor, offset: -2 * unit)
            drawBadge(in: context)
        case .unavailable:
            drawMicrophone(color: .black)
            NSColor.black.withAlphaComponent(0.6).set()
            rect.fill(using: .destinationIn)
        }
    }

    private func drawMicrophone(color: NSColor, offset: CGFloat = 0) {
        let configuration = NSImage.SymbolConfiguration(pointSize: 15 * unit, weight: .regular)
        guard
            let symbol = NSImage(systemSymbolName: "mic", accessibilityDescription: nil)?
                .withSymbolConfiguration(configuration)
        else { return }

        let size = symbol.size
        let frame = NSRect(
            x: rect.midX - size.width / 2 + offset, y: rect.midY - size.height / 2,
            width: size.width, height: size.height
        )
        guard let context = NSGraphicsContext.current?.cgContext else { return }

        context.beginTransparencyLayer(auxiliaryInfo: nil)
        symbol.draw(in: frame)
        color.set()
        frame.fill(using: .sourceIn)
        context.endTransparencyLayer()
    }

    private func drawSlash(in context: CGContext) {
        let inset = 2 * unit
        let slash = NSBezierPath()
        slash.move(to: NSPoint(x: rect.minX + inset, y: rect.midY + 7 * unit))
        slash.line(to: NSPoint(x: rect.maxX - inset, y: rect.midY - 7 * unit))
        slash.lineCapStyle = .round

        context.setBlendMode(.clear)
        slash.lineWidth = 3.8 * unit
        slash.stroke()

        context.setBlendMode(.normal)
        NSColor.systemRed.setStroke()
        slash.lineWidth = 1.6 * unit
        slash.stroke()
    }

    private func drawBadge(in context: CGContext) {
        let width = 10 * unit
        let height = 9 * unit
        let origin = NSPoint(x: rect.maxX - width - 0.2 * unit, y: rect.minY + 1.2 * unit)
        let triangle = roundedTriangle(
            NSRect(origin: origin, size: NSSize(width: width, height: height)), radius: 1.4 * unit)

        context.setBlendMode(.clear)
        triangle.lineWidth = 3 * unit
        triangle.lineJoinStyle = .round
        triangle.stroke()
        triangle.fill()

        context.setBlendMode(.normal)

        let fill = isDark ? NSColor.systemYellow : NSColor.systemOrange
        fill.setFill()
        triangle.fill()
        if !isDark {
            NSColor(white: 0, alpha: 0.35).setStroke()
            triangle.lineWidth = 0.6 * unit
            triangle.stroke()
        }

        NSColor.black.setFill()
        let bar = 1.5 * unit
        let center = origin.x + width / 2
        let stem = NSRect(x: center - bar / 2, y: origin.y + 3.4 * unit, width: bar, height: 3.5 * unit)
        NSBezierPath(roundedRect: stem, xRadius: bar / 2, yRadius: bar / 2).fill()
        NSBezierPath(
            ovalIn: NSRect(x: center - bar / 2, y: origin.y + 1.4 * unit, width: bar, height: bar)
        ).fill()
    }

    private func roundedTriangle(_ frame: NSRect, radius: CGFloat) -> NSBezierPath {
        let points = [
            NSPoint(x: frame.midX, y: frame.maxY),
            NSPoint(x: frame.maxX, y: frame.minY),
            NSPoint(x: frame.minX, y: frame.minY),
        ]
        let path = NSBezierPath()
        path.move(to: NSPoint(x: (points[2].x + points[0].x) / 2, y: (points[2].y + points[0].y) / 2))
        for index in points.indices {
            path.appendArc(
                from: points[index], to: points[(index + 1) % points.count], radius: radius)
        }
        path.close()
        return path
    }
}
