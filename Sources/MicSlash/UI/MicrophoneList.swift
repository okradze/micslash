import AppKit

@MainActor
final class MicrophoneList: NSScrollView {
    private let inputs = NSStackView()
    private var rows: [NSButton] = []
    private var devices: [MicDevice] = []

    var onSelection: ((MicDevice, Bool) -> Void)?

    init() {
        super.init(frame: .zero)

        contentView = TopAlignedClipView()
        hasVerticalScroller = true
        drawsBackground = false
        autohidesScrollers = true

        inputs.orientation = .vertical
        inputs.alignment = .leading
        inputs.translatesAutoresizingMaskIntoConstraints = false
        documentView = inputs

        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 376),
            heightAnchor.constraint(equalToConstant: 112),
            inputs.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            inputs.topAnchor.constraint(equalTo: contentView.topAnchor),
            inputs.widthAnchor.constraint(equalTo: contentView.widthAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    func update(_ controller: MicrophoneController) {
        devices = controller.devices

        if rows.count != devices.count || inputs.arrangedSubviews.isEmpty {
            rebuildRows()
        }

        for (button, device) in zip(rows, devices) {
            let managed = controller.isManaged(device)
            let label = device.muted.map { $0 ? "Muted" : "Live" } ?? "Unsupported"
            let detail = managed ? label : device.isVirtual ? "Virtual, not managed" : "Excluded"
            let title = "\(device.name)  ·  \(detail)"

            button.identifier = .init(device.uid)
            button.state = managed ? .on : .off

            if button.title != title {
                button.title = title
                button.toolTip = title
            }
        }
    }

    private func rebuildRows() {
        for view in inputs.arrangedSubviews {
            inputs.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        rows.removeAll()

        if devices.isEmpty {
            inputs.addArrangedSubview(NSTextField(labelWithString: "No microphone detected"))
            return
        }

        for _ in devices {
            let button = NSButton(checkboxWithTitle: "", target: self, action: #selector(selectionChanged))
            button.lineBreakMode = .byTruncatingMiddle
            button.widthAnchor.constraint(lessThanOrEqualToConstant: 349).isActive = true

            inputs.addArrangedSubview(button)
            rows.append(button)
        }
    }

    @objc private func selectionChanged(_ sender: NSButton) {
        guard let device = devices.first(where: { $0.uid == sender.identifier?.rawValue }) else { return }

        onSelection?(device, sender.state == .on)
    }
}

private final class TopAlignedClipView: NSClipView {
    override var isFlipped: Bool { true }
}
