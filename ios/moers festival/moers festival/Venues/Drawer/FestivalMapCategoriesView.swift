import UIKit

/// Uses the same system glass button configurations as the programme day selector.
final class FestivalMapCategoriesView: UIView, UIScrollViewDelegate {
    var onSelect: ((FestivalMapFilter) -> Void)?
    private(set) var selectedFilter: FestivalMapFilter = .all
    private let scrollView = UIScrollView()
    private let stackView = UIStackView()
    private var buttons: [UIButton] = []
    private var lastViewportSize: CGSize = .zero
    private var lastContentSize: CGSize = .zero
    private var needsSelectionLayout = true
    private lazy var feedbackGenerator: UISelectionFeedbackGenerator = {
        if #available(iOS 17.5, *) { return UISelectionFeedbackGenerator(view: self) }
        return UISelectionFeedbackGenerator()
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .always
        scrollView.delegate = self
        addSubview(scrollView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 10
        stackView.isLayoutMarginsRelativeArrangement = true
        stackView.insetsLayoutMarginsFromSafeArea = false
        stackView.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 4, leading: 16, bottom: 10, trailing: 16)
        scrollView.addSubview(stackView)
        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            stackView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            stackView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stackView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            scrollView.frameLayoutGuide.heightAnchor.constraint(equalTo: scrollView.contentLayoutGuide.heightAnchor)
        ])
        buttons = FestivalMapFilter.allCases.map { filter in
            let button = UIButton(configuration: Self.configuration(for: filter, selected: filter == .all, traits: traitCollection))
            button.configurationUpdateHandler = { button in
                button.configuration = Self.configuration(for: filter, selected: button.isSelected, traits: button.traitCollection)
            }
            button.titleLabel?.adjustsFontForContentSizeCategory = true
            button.changesSelectionAsPrimaryAction = false
            button.setContentCompressionResistancePriority(.required, for: .horizontal)
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
            button.accessibilityIdentifier = "FestivalMapCategory-\(filter.rawValue)"
            button.addAction(UIAction { [weak self] _ in
                guard let self else { return }
                self.select(filter, animated: true, isUserInitiated: true)
                self.onSelect?(filter)
            }, for: .touchUpInside)
            button.addAction(UIAction { [weak self] _ in self?.feedbackGenerator.prepare() }, for: .touchDown)
            stackView.addArrangedSubview(button)
            return button
        }
        select(.all)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (self: FestivalMapCategoriesView, _) in
            self.buttons.forEach { $0.setNeedsUpdateConfiguration() }
            self.needsSelectionLayout = true
            self.invalidateIntrinsicContentSize()
            self.setNeedsLayout()
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    convenience init(feedbackGenerator: UISelectionFeedbackGenerator) {
        self.init(frame: .zero)
        self.feedbackGenerator = feedbackGenerator
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        scrollView.layoutIfNeeded()
        if needsSelectionLayout || scrollView.bounds.size != lastViewportSize || scrollView.contentSize != lastContentSize {
            needsSelectionLayout = false
            lastViewportSize = scrollView.bounds.size
            lastContentSize = scrollView.contentSize
            scrollToSelection(animated: false)
        }
    }

    func scrollViewDidChangeAdjustedContentInset(_ scrollView: UIScrollView) {
        needsSelectionLayout = true
        setNeedsLayout()
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: stackView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height)
    }

    func select(_ filter: FestivalMapFilter, animated: Bool = false, isUserInitiated: Bool = false) {
        let selectionChanged = selectedFilter != filter
        selectedFilter = filter
        for (button, category) in zip(buttons, FestivalMapFilter.allCases) {
            button.isSelected = category == filter
        }
        layoutIfNeeded()
        scrollView.layoutIfNeeded()
        scrollToSelection(animated: animated && !UIAccessibility.isReduceMotionEnabled)
        if selectionChanged, isUserInitiated {
            if #available(iOS 17.5, *), let button = buttons.first(where: { $0.isSelected }) {
                feedbackGenerator.selectionChanged(at: button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: self))
            } else {
                feedbackGenerator.selectionChanged()
            }
            feedbackGenerator.prepare()
        }
    }

    private func scrollToSelection(animated: Bool) {
        guard let button = buttons.first(where: { $0.isSelected }) else { return }
        let insets = scrollView.adjustedContentInset
        let visibleWidth = scrollView.bounds.width - insets.left - insets.right
        guard visibleWidth > 0 else { return }
        let centeredX = button.convert(button.bounds, to: scrollView).midX - insets.left - visibleWidth / 2
        let minimumX = -insets.left
        let maximumX = max(minimumX, scrollView.contentSize.width - scrollView.bounds.width + insets.right)
        scrollView.setContentOffset(CGPoint(x: min(max(centeredX, minimumX), maximumX), y: 0), animated: animated)
    }

    private static let selectedForeground = UIColor { $0.userInterfaceStyle == .dark ? .black : .white }

    private static func configuration(for filter: FestivalMapFilter, selected: Bool, traits: UITraitCollection) -> UIButton.Configuration {
        var configuration: UIButton.Configuration
        if #available(iOS 26, *) {
            configuration = selected ? .prominentGlass() : .glass()
        } else {
            configuration = selected ? .filled() : .gray()
        }
        configuration.title = filter.title
        configuration.image = UIImage(systemName: filter.symbol)
        configuration.imagePadding = 8
        configuration.cornerStyle = .capsule
        configuration.baseBackgroundColor = selected ? .label : nil
        configuration.baseForegroundColor = selected ? selectedForeground : .label
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 15, bottom: 12, trailing: 15)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .systemFont(ofSize: 17, weight: .semibold), compatibleWith: traits)
            attributes.foregroundColor = selected ? Self.selectedForeground : .label
            return attributes
        }
        return configuration
    }

    nonisolated deinit {}
}

#if DEBUG
#Preview("Map categories • UIKit", traits: .fixedLayout(width: 380, height: 64)) {
    FestivalMapCategoriesView()
}
#endif
