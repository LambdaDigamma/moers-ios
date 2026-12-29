//
//  EventSectionHeaderView.swift
//  Moers
//
//  Created by Codex on 28.06.26.
//

import UIKit

final class EventSectionHeaderView: UICollectionReusableView {
    private let titleLabel = UILabel()
    private let countLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        titleLabel.text = nil
        countLabel.text = nil
    }

    func configure(title: String, count: Int) {
        titleLabel.text = title
        countLabel.text = count > 0 ? count.formatted() : nil
        accessibilityLabel = title
        accessibilityValue = countLabel.text
    }

    private func setup() {
        isAccessibilityElement = true
        accessibilityTraits = .header
        titleLabel.numberOfLines = 0
        titleLabel.font = .mmEventPreferredFont(forTextStyle: .title2, weight: .bold)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textColor = .label

        countLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        countLabel.font = .preferredFont(forTextStyle: .subheadline)
        countLabel.adjustsFontForContentSizeCategory = true
        countLabel.textColor = .secondaryLabel
        countLabel.textAlignment = .natural
        countLabel.setContentHuggingPriority(.required, for: .horizontal)

        let stackView = UIStackView(arrangedSubviews: [titleLabel, countLabel])
        stackView.axis = .horizontal
        stackView.alignment = .lastBaseline
        stackView.spacing = 12
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stackView.topAnchor.constraint(equalTo: topAnchor),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
        ])
    }
    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}

#Preview("Events · Section", traits: .fixedLayout(width: 350, height: 50)) {
    let header = EventSectionHeaderView()
    header.configure(title: String(localized: "Upcoming"), count: 6)
    return header
}
