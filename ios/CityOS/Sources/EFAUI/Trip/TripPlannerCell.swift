import EFAAPI
import UIKit

final class TripPlannerCell: UICollectionViewListCell {
    private let origin = UIButton(configuration: .plain())
    private let destination = UIButton(configuration: .plain())
    private let swap = UIButton(configuration: .gray())
    private let swapColumn = UIView()
    var select: ((TransitLocationSearchMode) -> Void)?
    var onSwap: (() -> Void)?
    var onShortcut: ((TransitLocationSearchMode, TransitLocation?) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = false
        configure(origin, mode: .departure, marker: "a.circle")
        configure(destination, mode: .arrival, marker: "b.circle")
        configureSwap()

        let separator = divider()
        let fields = UIStackView.transit([origin, separator, destination], spacing: 0)
        let route = UIStackView.transit([fields, swapColumn], axis: .horizontal, spacing: 10)
        // Keep the arrows between the two stops even when only one name wraps.
        swap.translatesAutoresizingMaskIntoConstraints = false
        swapColumn.addSubview(swap)
        NSLayoutConstraint.activate([
            swap.leadingAnchor.constraint(equalTo: swapColumn.leadingAnchor),
            swap.trailingAnchor.constraint(equalTo: swapColumn.trailingAnchor),
            swap.centerYAnchor.constraint(equalTo: separator.centerYAnchor)
        ])
        contentView.directionalLayoutMargins = .init(top: 2, leading: 16, bottom: 2, trailing: 12)
        contentView.pinTransitContent(route, to: contentView.layoutMarginsGuide)
        accessibilityElements = [origin, destination, swap]
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: TripPlannerCell, _) in cell.updateFonts() }
        updateFonts()
    }

    private func updateFonts() {
        origin.setTransitTitleStyle(.body, for: traitCollection)
        destination.setTransitTitleStyle(.body, for: traitCollection)
        invalidateIntrinsicContentSize()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func divider() -> UIView {
        let divider = UIView()
        let rule = UIView()
        rule.backgroundColor = .separator
        rule.heightAnchor.constraint(equalToConstant: 1 / max(1, traitCollection.displayScale)).isActive = true
        let markerWidth = origin.configuration?.image?.size.width ?? 24
        divider.directionalLayoutMargins = .init(top: 0, leading: markerWidth + 12, bottom: 0, trailing: 0)
        divider.pinTransitContent(rule, to: divider.layoutMarginsGuide)
        let dots = UIImageView(image: UIImage(systemName: "ellipsis", withConfiguration: UIImage.SymbolConfiguration(pointSize: 13)))
        dots.tintColor = .tertiaryLabel
        dots.transform = CGAffineTransform(rotationAngle: .pi / 2)
        dots.translatesAutoresizingMaskIntoConstraints = false
        divider.addSubview(dots)
        NSLayoutConstraint.activate([
            dots.centerXAnchor.constraint(equalTo: divider.leadingAnchor, constant: markerWidth / 2),
            dots.centerYAnchor.constraint(equalTo: divider.centerYAnchor)
        ])
        return divider
    }

    private func configure(_ button: UIButton, mode: TransitLocationSearchMode, marker: String) {
        let symbol = UIImage.SymbolConfiguration(pointSize: 22)
        button.contentHorizontalAlignment = .leading
        button.configuration?.image = UIImage(systemName: marker, withConfiguration: symbol)
        button.configuration?.imageColorTransformer = .init { _ in .secondaryLabel }
        button.configuration?.contentInsets = .init(top: 10, leading: 0, bottom: 10, trailing: 0)
        button.configuration?.imagePadding = 12
        button.configuration?.titleLineBreakMode = .byWordWrapping
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 50).isActive = true
        button.accessibilityIdentifier = mode == .departure ? "transit.origin" : "transit.destination"
        button.accessibilityLabel = mode == .departure ? String(localized: "From", bundle: .module) : String(localized: "To", bundle: .module)
        button.addAction(UIAction { [weak self] _ in self?.select?(mode) }, for: .primaryActionTriggered)
    }

    private func configureSwap() {
        let width = swap.widthAnchor.constraint(equalToConstant: 44)
        width.priority = .init(999)
        width.isActive = true
        swap.heightAnchor.constraint(equalTo: swap.widthAnchor).isActive = true
        swap.configuration?.image = UIImage(systemName: "arrow.up.arrow.down")
        swap.configuration?.preferredSymbolConfigurationForImage = .init(pointSize: 17, weight: .medium)
        swap.configuration?.contentInsets = .zero
        swap.configuration?.cornerStyle = .capsule
        swap.configuration?.baseForegroundColor = .label
        swap.accessibilityIdentifier = "transit.swap"
        swap.accessibilityLabel = String(localized: "Swap starting point and destination", bundle: .module)
        swap.addAction(UIAction { [weak self] _ in self?.onSwap?() }, for: .primaryActionTriggered)
    }

    func apply(_ model: TripSearchViewModel, swapping: Bool = false) {
        let saved = model.savedStops
        UIView.performWithoutAnimation {
            set(origin, mode: .departure, location: model.origin, saved: saved)
            set(destination, mode: .arrival, location: model.destination, saved: saved)
            swapColumn.isHidden = model.origin == nil && model.destination == nil
            swap.isHidden = swapColumn.isHidden
        }
        if swapping { animateSwap() }
    }

    private func set(_ button: UIButton, mode: TransitLocationSearchMode, location: TransitLocation?, saved: [TransitLocation]) {
        let title = location?.displayName ?? mode.title
        var configuration = button.configuration
        configuration?.title = title
        configuration?.baseForegroundColor = location == nil ? .secondaryLabel : .label
        button.configuration = configuration
        button.accessibilityValue = title
        let shortcuts = saved.map { stop in
            let action = UIAction(title: stop.displayName, state: stop.transitID == location?.transitID ? .on : .off) { [weak self] _ in
                self?.onShortcut?(mode, stop)
            }
            action.accessibilityIdentifier = "transit.shortcut.\(stop.transitID)"
            return action
        }
        var groups: [UIMenuElement] = []
        if !shortcuts.isEmpty { groups.append(UIMenu(options: .displayInline, children: shortcuts)) }
        if location != nil {
            let clear = UIAction(title: String(localized: "Clear selection", bundle: .module), image: UIImage(systemName: "xmark.circle")) { [weak self] _ in
                self?.onShortcut?(mode, nil)
            }
            clear.accessibilityIdentifier = "transit.shortcut.clear"
            groups.append(clear)
        }
        button.menu = groups.isEmpty ? nil : UIMenu(children: groups)
    }

    private func animateSwap() {
        UISelectionFeedbackGenerator().selectionChanged()
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        // Animate only the new titles. A push transition also draws both old titles.
        for button in [origin, destination] {
            guard let label = button.titleLabel else { continue }
            label.transform = CGAffineTransform(translationX: 0, y: button === origin ? 6 : -6)
            label.alpha = 0.25
            UIView.animate(withDuration: 0.22, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) {
                label.transform = .identity
                label.alpha = 1
            }
        }
        let turn = CABasicAnimation(keyPath: "transform.rotation")
        turn.fromValue = -Double.pi
        turn.toValue = 0
        turn.duration = 0.28
        turn.timingFunction = CAMediaTimingFunction(name: .easeOut)
        swap.imageView?.layer.add(turn, forKey: "swap")
    }

    nonisolated deinit {}
}

#Preview("Choose stops", traits: .fixedLayout(width: 350, height: 105)) {
    let cell = TripPlannerCell()
    cell.apply(TripSearchViewModel(transitService: StaticTransitService(), origin: TransitStops.moers, destination: TransitStops.suggestions.last))
    return cell
}
