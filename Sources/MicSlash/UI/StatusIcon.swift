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

        MicrophoneGlyph.draw(in: context, muted: muted, color: NSColor.black.cgColor)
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

        let color: NSColor = state == .live || state == .unavailable ? .black : .labelColor
        let offset = state == .partial ? -2 * unit : 0
        let scale = rect.width / 72 * 0.95

        context.saveGState()
        context.translateBy(x: rect.midX + offset, y: rect.midY)
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -36, y: -36)
        MicrophoneGlyph.draw(
            in: context, muted: state == .muted, color: color.cgColor, weight: 5.6,
            slashColor: state == .muted ? NSColor.systemRed.cgColor : nil)
        context.restoreGState()

        if state == .partial {
            drawBadge(in: context)
        } else if state == .unavailable {
            NSColor.black.withAlphaComponent(0.6).set()
            rect.fill(using: .destinationIn)
        }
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
