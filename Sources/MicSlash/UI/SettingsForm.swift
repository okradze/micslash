import AppKit

/// A rounded group of rows, like the grouped forms in System Settings.
@MainActor
final class SettingsGroup: NSView {
    private let rows = NSStackView()

    init(_ views: [NSView] = []) {
        super.init(frame: .zero)

        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false

        rows.orientation = .vertical
        rows.alignment = .centerX
        rows.spacing = 0
        rows.translatesAutoresizingMaskIntoConstraints = false
        addSubview(rows)

        NSLayoutConstraint.activate([
            rows.leadingAnchor.constraint(equalTo: leadingAnchor),
            rows.trailingAnchor.constraint(equalTo: trailingAnchor),
            rows.topAnchor.constraint(equalTo: topAnchor),
            rows.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        setRows(views)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    func setRows(_ views: [NSView]) {
        for view in rows.arrangedSubviews {
            rows.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        for (index, view) in views.enumerated() {
            if index > 0 {
                let separator = NSBox()
                separator.boxType = .separator
                rows.addArrangedSubview(separator)
                separator.widthAnchor.constraint(equalTo: rows.widthAnchor, constant: -24).isActive = true
            }

            rows.addArrangedSubview(view)
            view.widthAnchor.constraint(equalTo: rows.widthAnchor).isActive = true
        }
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        guard let layer else { return }

        layer.cornerRadius = 10
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.5

        effectiveAppearance.performAsCurrentDrawingAppearance {
            let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            layer.backgroundColor = NSColor(white: dark ? 1 : 0, alpha: dark ? 0.05 : 0.03).cgColor
            layer.borderColor = NSColor(white: dark ? 1 : 0, alpha: dark ? 0.08 : 0.1).cgColor
        }
    }
}

/// A row with a title and optional detail on the left and a control on the right.
@MainActor
class SettingsRow: NSView {
    let titleLabel = NSTextField(labelWithString: "")
    let detailLabel = NSTextField(wrappingLabelWithString: "")

    init(title: String, detail: String? = nil, accessory: NSView) {
        super.init(frame: .zero)

        translatesAutoresizingMaskIntoConstraints = false

        titleLabel.stringValue = title
        titleLabel.font = .systemFont(ofSize: 13)
        titleLabel.lineBreakMode = .byTruncatingMiddle
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        detailLabel.font = .systemFont(ofSize: 11)
        detailLabel.textColor = .secondaryLabelColor
        detailLabel.preferredMaxLayoutWidth = 300
        self.detail = detail

        let text = NSStackView(views: [titleLabel, detailLabel])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 2
        text.translatesAutoresizingMaskIntoConstraints = false
        addSubview(text)

        accessory.translatesAutoresizingMaskIntoConstraints = false
        accessory.setContentCompressionResistancePriority(.required, for: .horizontal)
        addSubview(accessory)

        NSLayoutConstraint.activate([
            text.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            text.centerYAnchor.constraint(equalTo: centerYAnchor),
            text.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: 9),
            text.trailingAnchor.constraint(lessThanOrEqualTo: accessory.leadingAnchor, constant: -12),
            accessory.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            accessory.centerYAnchor.constraint(equalTo: centerYAnchor),
            accessory.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: 6),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 40),
        ])

        let snug = heightAnchor.constraint(equalToConstant: 0)
        snug.priority = .defaultLow
        snug.isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    var detail: String? {
        get { detailLabel.isHidden ? nil : detailLabel.stringValue }
        set {
            detailLabel.stringValue = newValue ?? ""
            detailLabel.isHidden = newValue?.isEmpty ?? true
        }
    }
}

@MainActor
enum SettingsForm {
    static func toggle(_ on: Bool, target: AnyObject?, action: Selector?) -> NSSwitch {
        let control = NSSwitch()
        control.controlSize = .small
        control.state = on ? .on : .off
        control.target = target
        control.action = action
        return control
    }

    static func header(_ title: String, note: String? = nil) -> NSView {
        let label = NSTextField(labelWithString: title)
        label.font = .boldSystemFont(ofSize: 13)

        let stack = NSStackView(views: [label])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 2
        stack.edgeInsets = NSEdgeInsets(top: 0, left: 4, bottom: 0, right: 4)

        if let note {
            let detail = NSTextField(wrappingLabelWithString: note)
            detail.font = .systemFont(ofSize: 11)
            detail.textColor = .secondaryLabelColor
            stack.addArrangedSubview(detail)
        }

        return stack
    }
}
