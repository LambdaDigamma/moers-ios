import UIKit

final class EventFilterBar: UIScrollView {
    var onToggle: ((EventQuickFilter) -> Void)?
    private let stack = UIStackView()

    var preferredHeight: CGFloat {
        ceil(stack.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        showsHorizontalScrollIndicator = false
        contentInsetAdjustmentBehavior = .always
        stack.insetsLayoutMarginsFromSafeArea = false
        stack.spacing = 10
        stack.isLayoutMarginsRelativeArrangement = true
        stack.directionalLayoutMargins = .init(top: 4, leading: 16, bottom: 10, trailing: 16)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor)
        ])
        for item in EventQuickFilter.all {
            let button = UIButton(primaryAction: UIAction { [weak self] _ in self?.onToggle?(item) })
            button.accessibilityIdentifier = "events.quickFilter.\(item.id)"
            button.accessibilityLabel = item.title
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
            stack.addArrangedSubview(button)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(filter: EventFilter, supportsFree: Bool) {
        for (item, view) in zip(EventQuickFilter.all, stack.arrangedSubviews) {
            guard let button = view as? UIButton else { continue }
            button.isHidden = item == .free && !supportsFree
            let selected = item.option.isSelected(in: filter)
            guard button.configuration?.title == nil || button.isSelected != selected else { continue }
            button.isSelected = selected
            button.configuration = configuration(for: item, isSelected: selected)
            button.titleLabel?.adjustsFontForContentSizeCategory = true
        }
    }

    private func configuration(for filter: EventQuickFilter, isSelected: Bool) -> UIButton.Configuration {
        var config: UIButton.Configuration
        if #available(iOS 26, *) {
            config = isSelected ? .prominentGlass() : .glass()
        } else {
            config = isSelected ? .filled() : .gray()
        }
        let foreground = isSelected ? UIColor.systemBackground : .label
        config.baseBackgroundColor = isSelected ? .label : nil
        config.baseForegroundColor = foreground
        config.cornerStyle = .capsule
        config.contentInsets = .init(top: 12, leading: 15, bottom: 12, trailing: 15)
        config.title = filter.title
        config.image = UIImage(systemName: filter.systemImageName)
        config.imagePadding = 6
        config.preferredSymbolConfigurationForImage = .init(textStyle: .body)
        config.titleLineBreakMode = .byClipping
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var attributes = incoming
            attributes.foregroundColor = foreground
            attributes.font = UIFont.mmEventPreferredFont(forTextStyle: .body, weight: .semibold)
            return attributes
        }
        return config
    }

    nonisolated deinit {}
}

#Preview("Event filters", traits: .fixedLayout(width: 390, height: 64)) {
    let bar = EventFilterBar()
    bar.update(filter: EventFilter(), supportsFree: true)
    return bar
}
