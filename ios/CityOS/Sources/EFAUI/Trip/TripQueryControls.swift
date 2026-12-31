import EFAAPI
import UIKit

final class TripQueryControls: UIView {
    private let time = UIButton()
    private let earlier = UIButton()
    private let later = UIButton()
    private let controls = UIStackView()
    private let pages = UIStackView()
    private let earlierTitle = String(localized: "Earlier", bundle: .module)
    private let laterTitle = String(localized: "Later", bundle: .module)
    private lazy var pageWidth = earlier.widthAnchor.constraint(equalToConstant: 44)
    private var showsTitles: Bool?
    var onOptions: (() -> Void)?
    var onEarlier: (() -> Void)?
    var onLater: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        directionalLayoutMargins = .init(top: 4, leading: 20, bottom: 6, trailing: 20)
        configureControls()
        controls.spacing = 8
        controls.alignment = .center
        controls.addArrangedSubview(time)
        controls.addArrangedSubview(UIView())
        controls.addArrangedSubview(pages)
        pinTransitContent(controls, to: readableContentGuide)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        // A wrapped button can report its compressed width after a fold or a time change.
        // Measure the full title before deciding whether there is space for the page labels.
        guard let configuration = time.configuration, let title = configuration.title else { return }
        let font = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: traitCollection)
        let insets = configuration.contentInsets
        let timeWidth = ceil(title.size(withAttributes: [.font: font]).width + font.pointSize * 1.5)
            + insets.leading + insets.trailing + configuration.imagePadding
        let textWidth = max(earlierTitle.size(withAttributes: [.font: font]).width, laterTitle.size(withAttributes: [.font: font]).width)
        let labeledWidth = ceil(textWidth + font.pointSize) + 48
        let needed = timeWidth + controls.spacing * 2 + pages.spacing + labeledWidth * 2
        let show = readableContentGuide.layoutFrame.width >= needed
        pageWidth.constant = show ? labeledWidth : max(44, ceil(font.pointSize) + 20)
        guard show != showsTitles else { return }
        showsTitles = show
        for button in [earlier, later] {
            var configuration = button.configuration
            configuration?.title = show ? (button === earlier ? earlierTitle : laterTitle) : nil
            let inset: CGFloat = show ? 14 : 0
            configuration?.contentInsets = .init(top: 8, leading: inset, bottom: 8, trailing: inset)
            button.configuration = configuration
        }
    }

    var preferredHeight: CGFloat {
        let size = CGSize(width: max(1, readableContentGuide.layoutFrame.width), height: 0)
        let margins = directionalLayoutMargins.top + directionalLayoutMargins.bottom
        guard size.width > 1 else { return 44 + margins }
        let content = controls.systemLayoutSizeFitting(
            size, withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel
        )
        return max(44, ceil(content.height)) + margins
    }

    private func configureControls() {
        for button in [time, earlier, later] {
            var configuration: UIButton.Configuration
            if #available(iOS 26, *) {
                configuration = .glass()
            } else {
                configuration = .gray()
            }
            configuration.baseForegroundColor = .label
            configuration.cornerStyle = .capsule
            configuration.preferredSymbolConfigurationForImage = .init(textStyle: .subheadline, scale: .medium)
            configuration.imagePadding = button === time ? 8 : 6
            configuration.contentInsets = .init(top: 8, leading: 14, bottom: 8, trailing: 14)
            configuration.titleLineBreakMode = button === time ? .byWordWrapping : .byTruncatingTail
            configuration.titleTextAttributesTransformer = .init { incoming in
                var attributes = incoming
                attributes.font = .preferredFont(forTextStyle: .subheadline)
                return attributes
            }
            button.configuration = configuration
            let height = button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
            height.priority = .init(999)
            height.isActive = true
            button.setContentHuggingPriority(.init(999), for: .horizontal)
        }
        time.accessibilityIdentifier = "transit.connections.options"
        time.accessibilityLabel = String(localized: "Time and options", bundle: .module)
        time.addAction(UIAction { [weak self] _ in self?.onOptions?() }, for: .primaryActionTriggered)
        earlier.configuration?.image = UIImage(systemName: "chevron.backward")
        earlier.accessibilityLabel = String(localized: "Earlier connections", bundle: .module)
        earlier.accessibilityIdentifier = "transit.earlier"
        earlier.addAction(UIAction { [weak self] _ in self?.onEarlier?() }, for: .primaryActionTriggered)
        later.configuration?.image = UIImage(systemName: "chevron.forward")
        later.configuration?.imagePlacement = .trailing
        later.accessibilityLabel = String(localized: "Later connections", bundle: .module)
        later.accessibilityIdentifier = "transit.later"
        later.addAction(UIAction { [weak self] _ in self?.onLater?() }, for: .primaryActionTriggered)
        pages.spacing = 8
        pages.distribution = .fillEqually
        pageWidth.isActive = true
        for button in [earlier, later] {
            button.setContentCompressionResistancePriority(.init(999), for: .horizontal)
            pages.addArrangedSubview(button)
        }
    }

    func apply(_ model: TripSearchViewModel, canGoEarlier: Bool, canGoLater: Bool, loading: TripSearchViewModel.Page? = nil) {
        let filtered = model.options.hasFilters
        time.configuration?.title = model.options.title
        time.configuration?.image = UIImage(systemName: filtered ? "line.3.horizontal.decrease.circle.fill" : "slider.horizontal.3")
        time.configuration?.baseForegroundColor = filtered ? .systemBlue : .label
        let filter = filtered ? String(localized: "Filters active", bundle: .module) : nil
        time.accessibilityValue = [model.options.title, filter].compactMap { $0 }.joined(separator: ", ")
        earlier.configuration?.showsActivityIndicator = loading == .earlier
        later.configuration?.showsActivityIndicator = loading == .later
        earlier.isEnabled = canGoEarlier && loading == nil
        later.isEnabled = canGoLater && loading == nil
        setNeedsLayout()
    }

    nonisolated deinit {}
}

#Preview("Connection controls", traits: .fixedLayout(width: 390, height: 54)) {
    let controls = TripQueryControls()
    controls.apply(.init(transitService: StaticTransitService(), origin: TransitStops.moers, destination: TransitStops.suggestions.last), canGoEarlier: true, canGoLater: true)
    return controls
}
