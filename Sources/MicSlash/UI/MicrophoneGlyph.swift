import CoreGraphics

enum MicrophoneGlyph {
    static func draw(
        in context: CGContext, muted: Bool, color: CGColor, weight: CGFloat = 3.6, slashColor: CGColor? = nil
    ) {
        context.saveGState()
        defer { context.restoreGState() }

        context.setLineCap(.round)
        context.setLineWidth(weight)
        context.setStrokeColor(color)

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
        context.setLineWidth(weight + 6.4)
        context.strokeLineSegments(between: slash)

        context.setBlendMode(.normal)
        if let slashColor { context.setStrokeColor(slashColor) }
        context.setLineWidth(weight)
        context.strokeLineSegments(between: slash)
    }
}
