//
//  NewsRowCell.swift
//  moers festival
//

import UIKit

/// A row of the story list: title and date, with a small picture at the trailing edge.
final class NewsRowCell: UICollectionViewCell {

    private let titleLabel = UILabel()
    private let metaLabel = UILabel()
    private let imageView = NewsImageView(frame: .zero)
    private let separator = UIView()

    /// The picture, as the source of a zoom transition.
    var thumbnailView: NewsImageView { imageView }

    override init(frame: CGRect) {
        super.init(frame: frame)

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 3

        metaLabel.font = .preferredFont(forTextStyle: .footnote)
        metaLabel.adjustsFontForContentSizeCategory = true
        metaLabel.textColor = .secondaryLabel
        metaLabel.numberOfLines = 0

        imageView.layer.cornerRadius = 12
        separator.backgroundColor = .separator

        let text = UIStackView(arrangedSubviews: [titleLabel, metaLabel])
        text.axis = .vertical
        text.spacing = 4

        let row = UIStackView(arrangedSubviews: [text, imageView])
        row.alignment = .top
        row.spacing = 16

        isAccessibilityElement = true
        accessibilityTraits = .button

        for view in [row, separator] {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
        }

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 14),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -14),

            imageView.widthAnchor.constraint(equalToConstant: 84),
            imageView.heightAnchor.constraint(equalTo: imageView.widthAnchor, multiplier: NewsCardCell.Style.story.mediaAspect),

            separator.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            separator.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            separator.heightAnchor.constraint(equalToConstant: 1 / traitCollection.displayScale)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with item: NewsItem) {
        titleLabel.text = item.title
        metaLabel.text = item.metaText
        imageView.isHidden = item.image == nil
        imageView.load(item.image?.url, width: 84)
        accessibilityLabel = item.accessibilityText
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        contentView.alpha = state.isHighlighted ? 0.6 : 1
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}

/// A picture tile of the grid.
final class NewsTileCell: UICollectionViewCell {

    private let imageView = NewsImageView(frame: .zero)

    /// The picture, as the source of a zoom transition.
    var thumbnailView: NewsImageView { imageView }

    override init(frame: CGRect) {
        super.init(frame: frame)

        imageView.layer.cornerRadius = 6
        imageView.frame = contentView.bounds
        imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        contentView.addSubview(imageView)

        isAccessibilityElement = true
        accessibilityTraits = [.button, .image]
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with item: NewsItem) {
        imageView.load(item.image?.url, width: 200)
        accessibilityLabel = item.accessibilityText
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        contentView.alpha = state.isHighlighted ? 0.6 : 1
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}

/// The title of a section, with an optional link at the trailing edge.
final class NewsSectionHeaderView: UICollectionReusableView {

    private let titleLabel = UILabel()
    private let linkButton = UIButton(configuration: .plain())

    override init(frame: CGRect) {
        super.init(frame: frame)

        let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .title2)
        titleLabel.font = UIFont(descriptor: descriptor.withSymbolicTraits(.traitBold) ?? descriptor, size: 0)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityTraits = .header

        linkButton.configuration?.contentInsets = .zero
        linkButton.configuration?.image = UIImage(systemName: "arrow.up.right")
        linkButton.configuration?.imagePlacement = .trailing
        linkButton.configuration?.imagePadding = 4
        linkButton.configuration?.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .footnote)
        linkButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        linkButton.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [titleLabel, linkButton])
        row.alignment = .firstBaseline
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(title: String?, link: ContentLink?, open: @escaping (URL) -> Void) {
        titleLabel.text = title
        linkButton.isHidden = link == nil
        linkButton.configuration?.title = link?.title
        // The identifier makes a new configuration replace the action of the previous one.
        linkButton.addAction(UIAction(identifier: .init("news.header.link")) { _ in
            if let url = link?.url { open(url) }
        }, for: .primaryActionTriggered)
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}
