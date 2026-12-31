import UIKit

/// A shared time column keeps the rail continuous across self-sizing collection view cells.
final class TransitTimelineView: UIView {
    enum Position { case start, middle, end, only, ride, transfer }

    private var hasTimes = true
    private var isLabel = false
    private let topLine = UIView()
    private let bottomLine = UIView()
    private let dot = UIView()
    private let core = UIView()
    private let row: UIStackView
    private let leading: UIView
    private let railCenter: NSLayoutConstraint
    private let clockWidth: NSLayoutConstraint

    init(leading: UIView, content: UIView, centeredOn label: UILabel? = nil, connector: UIImageView? = nil) {
        self.leading = leading
        row = UIStackView.transit([leading, content], axis: .horizontal)
        railCenter = dot.centerXAnchor.constraint(equalTo: row.leadingAnchor)
        clockWidth = leading.widthAnchor.constraint(equalToConstant: 0)
        super.init(frame: .zero)
        directionalLayoutMargins = .zero
        pinTransitContent(row, to: layoutMarginsGuide)
        for marker in [topLine, bottomLine, dot, core] {
            marker.translatesAutoresizingMaskIntoConstraints = false
            addSubview(marker)
        }
        let y = label.map { dot.centerYAnchor.constraint(equalTo: $0.firstBaselineAnchor, constant: -6) }
        NSLayoutConstraint.activate([
            railCenter,
            y ?? dot.centerYAnchor.constraint(equalTo: centerYAnchor),
            dot.heightAnchor.constraint(equalToConstant: 14),
            dot.widthAnchor.constraint(equalTo: dot.heightAnchor),
            core.centerXAnchor.constraint(equalTo: dot.centerXAnchor),
            core.centerYAnchor.constraint(equalTo: dot.centerYAnchor),
            core.heightAnchor.constraint(equalToConstant: 7),
            core.widthAnchor.constraint(equalTo: core.heightAnchor),
            topLine.centerXAnchor.constraint(equalTo: dot.centerXAnchor),
            topLine.widthAnchor.constraint(equalToConstant: 4),
            topLine.topAnchor.constraint(equalTo: topAnchor),
            topLine.bottomAnchor.constraint(equalTo: dot.centerYAnchor),
            bottomLine.centerXAnchor.constraint(equalTo: dot.centerXAnchor),
            bottomLine.widthAnchor.constraint(equalToConstant: 4),
            bottomLine.topAnchor.constraint(equalTo: dot.centerYAnchor),
            bottomLine.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        if let connector {
            connector.translatesAutoresizingMaskIntoConstraints = false
            addSubview(connector)
            NSLayoutConstraint.activate([
                connector.centerXAnchor.constraint(equalTo: dot.centerXAnchor),
                connector.centerYAnchor.constraint(equalTo: dot.centerYAnchor),
                connector.widthAnchor.constraint(lessThanOrEqualToConstant: 22),
                connector.heightAnchor.constraint(lessThanOrEqualTo: heightAnchor)
            ])
        }
        dot.layer.cornerRadius = 7
        core.layer.cornerRadius = 3.5
        core.backgroundColor = .systemBackground
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: TransitTimelineView, _) in view.updateLayout() }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(position: Position, color: UIColor, emphasized: Bool, padding: CGFloat, hasTimes: Bool = true) {
        let transfer = position == .transfer
        self.hasTimes = hasTimes
        isLabel = position == .ride || transfer
        directionalLayoutMargins = .init(top: padding, leading: 0, bottom: padding, trailing: 0)
        updateLayout()
        topLine.backgroundColor = color
        bottomLine.backgroundColor = color
        dot.backgroundColor = color
        topLine.isHidden = transfer || position == .start || position == .only
        bottomLine.isHidden = transfer || position == .end || position == .only
        dot.isHidden = isLabel
        core.isHidden = isLabel || !emphasized
        dot.transform = emphasized ? .identity : CGAffineTransform(scaleX: 0.58, y: 0.58)
    }

    private func updateLayout() {
        let stacked = traitCollection.preferredContentSizeCategory >= .extraExtraLarge || !hasTimes
        let font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .monospacedDigitSystemFont(ofSize: 17, weight: .semibold), compatibleWith: traitCollection)
        // Use a two-digit hour in both 12-hour and 24-hour time.
        let example = TransitFormat.time(Date(timeIntervalSince1970: 32_400))
        let width = ceil((example as NSString).size(withAttributes: [.font: font]).width) + 2
        directionalLayoutMargins.leading = stacked ? 26 : 0
        clockWidth.constant = width
        clockWidth.isActive = !stacked
        leading.isHidden = !hasTimes
        row.axis = stacked ? .vertical : .horizontal
        row.alignment = stacked ? .fill : (isLabel ? .center : .top)
        row.spacing = stacked ? 3 : 32
        railCenter.constant = stacked ? -19 : width + 15
    }

    nonisolated deinit {}
}
