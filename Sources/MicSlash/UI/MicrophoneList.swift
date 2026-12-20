import AppKit

@MainActor
final class MicrophoneRow: SettingsRow {
    let toggle = SettingsForm.toggle(true, target: nil, action: nil)

    init() {
        super.init(title: "", accessory: toggle)
    }
}

@MainActor
final class MicrophoneList: NSView {
    private let group = SettingsGroup()
    private var rows: [MicrophoneRow] = []
    private var devices: [MicDevice]?

    var onSelection: ((MicDevice, Bool) -> Void)?
    var onRebuild: (() -> Void)?

    init() {
        super.init(frame: .zero)

        translatesAutoresizingMaskIntoConstraints = false
        addSubview(group)

        NSLayoutConstraint.activate([
            group.leadingAnchor.constraint(equalTo: leadingAnchor),
            group.trailingAnchor.constraint(equalTo: trailingAnchor),
            group.topAnchor.constraint(equalTo: topAnchor),
            group.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    func update(_ controller: MicrophoneController) {
        let current = controller.devices

        if devices?.map(\.uid) != current.map(\.uid) {
            devices = current
            rebuildRows(for: current)
        }

        devices = current

        for (row, device) in zip(rows, current) {
            let managed = controller.isManaged(device)
            let status = device.muted.map { $0 ? "Muted" : "Live" } ?? "Can’t be muted"

            row.identifier = .init(device.uid)
            row.titleLabel.stringValue = device.name
            row.titleLabel.toolTip = device.name
            row.detail = managed ? status : "Not muted by MicSlash"
            row.toggle.state = managed ? .on : .off
        }
    }

    private func rebuildRows(for devices: [MicDevice]) {
        rows = devices.map { _ in
            let row = MicrophoneRow()
            row.toggle.target = self
            row.toggle.action = #selector(selectionChanged)
            return row
        }

        if rows.isEmpty {
            group.setRows([SettingsRow(title: "No microphone detected", accessory: NSView())])
        } else {
            group.setRows(rows)
        }

        onRebuild?()
    }

    @objc private func selectionChanged(_ sender: NSSwitch) {
        guard let row = rows.first(where: { $0.toggle === sender }),
            let device = devices?.first(where: { $0.uid == row.identifier?.rawValue })
        else { return }

        onSelection?(device, sender.state == .on)
    }
}
