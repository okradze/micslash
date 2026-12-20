import AppKit

@MainActor
final class HUD {
    private static let side: CGFloat = 173

    private let panel = HUDPanel(
        contentRect: NSRect(x: 0, y: 0, width: HUD.side, height: HUD.side),
        styleMask: [.borderless, .nonactivatingPanel],
        backing: .buffered,
        defer: true
    )

    private let icon = NSImageView()
    private var dismissal: Task<Void, Never>?

    init() {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
        panel.animationBehavior = .none

        let background = NSView(frame: panel.frame)
        background.wantsLayer = true
        background.layer?.cornerRadius = 17
        background.layer?.cornerCurve = .continuous
        panel.contentView = background

        icon.contentTintColor = NSColor(srgbRed: 0.78, green: 0.78, blue: 0.78, alpha: 1)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.frame = background.bounds.insetBy(dx: 43, dy: 43)
        background.addSubview(icon)
    }

    @discardableResult
    func layout(_ state: MuteState, in area: NSRect, warning: String? = nil) -> NSView? {
        let solid = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
        panel.contentView?.layer?.backgroundColor =
            NSColor(srgbRed: 0.286, green: 0.286, blue: 0.286, alpha: solid ? 1 : 0.84).cgColor

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        icon.image = StatusIcon.hud(state)
        CATransaction.commit()

        icon.setAccessibilityLabel(warning ?? state.microphoneStatus)

        let half = Self.side / 2
        let origin = NSPoint(
            x: round(area.midX - half),
            y: round(area.minY + max(half, area.height * 0.2) - half))

        panel.setFrameOrigin(origin)
        return panel.contentView
    }

    func updateIfVisible(_ state: MuteState, warning: String?) {
        guard panel.isVisible, let screen = panel.screen else { return }

        layout(state, in: screen.frame, warning: warning)
    }

    func show(_ state: MuteState, warning: String? = nil) {
        dismissal?.cancel()
        let pointer = NSEvent.mouseLocation

        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? NSScreen.main
        else {
            hide()
            return
        }

        layout(state, in: screen.frame, warning: warning)
        panel.orderFrontRegardless()

        dismissal = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(1))
            } catch {
                return
            }

            guard !Task.isCancelled else { return }

            self?.hide()
        }
    }

    func hide() {
        dismissal?.cancel()
        dismissal = nil
        panel.orderOut(nil)
    }
}

private final class HUDPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
