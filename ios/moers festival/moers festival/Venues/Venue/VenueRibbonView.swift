import UIKit

/// A row of short facts, each with a small caption above its value, separated by hairlines like the ribbon in Apple Maps.
final class VenueRibbonView: UIView {
    struct Item {
        let caption: String
        let value: String
        var valueColor: UIColor = .label
    }

    private let scrollView = UIScrollView()
    private let stackView = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.alwaysBounceHorizontal = false
        addSubview(scrollView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 0
        scrollView.addSubview(stackView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stackView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stackView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            stackView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            scrollView.frameLayoutGuide.heightAnchor.constraint(equalTo: scrollView.contentLayoutGuide.heightAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(with items: [Item]) {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, item) in items.enumerated() {
            if index > 0 { stackView.addArrangedSubview(Self.separator()) }
            stackView.addArrangedSubview(Self.itemView(for: item, isFirst: index == 0, isLast: index == items.count - 1))
        }
        isAccessibilityElement = false
    }

    private static func itemView(for item: Item, isFirst: Bool, isLast: Bool) -> UIView {
        let caption = UILabel()
        caption.font = .preferredFont(forTextStyle: .footnote)
        caption.adjustsFontForContentSizeCategory = true
        caption.textColor = .secondaryLabel
        caption.text = item.caption
        let value = UILabel()
        value.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: .systemFont(ofSize: 20, weight: .regular))
        value.adjustsFontForContentSizeCategory = true
        value.textColor = item.valueColor
        value.text = item.value
        let column = UIStackView(arrangedSubviews: [caption, value])
        column.axis = .vertical
        column.alignment = .leading
        column.spacing = 2
        column.isLayoutMarginsRelativeArrangement = true
        column.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: isFirst ? 0 : 16, bottom: 0, trailing: isLast ? 0 : 16)
        column.isAccessibilityElement = true
        column.accessibilityLabel = "\(item.caption), \(item.value)"
        return column
    }

    private static func separator() -> UIView {
        let line = UIView()
        line.backgroundColor = .separator
        line.translatesAutoresizingMaskIntoConstraints = false
        line.widthAnchor.constraint(equalToConstant: 1 / 3).isActive = true
        line.heightAnchor.constraint(equalToConstant: 36).isActive = true
        return line
    }

    nonisolated deinit {}
}
