//
//  NewsBannerCell.swift
//  moers festival
//

import UIKit

/// A banner of a page: a picture in its own proportions with a title and a subtitle below it.
/// A banner that leads somewhere shows where with a symbol and reads as a button.
final class NewsBannerCell: UICollectionViewCell {

    private let imageView = NewsImageView(frame: .zero)
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let targetImageView = UIImageView()
    private var aspectConstraint: NSLayoutConstraint?
    private var isTappable = false

    /// The picture, as the source of a zoom transition.
    var thumbnailView: NewsImageView { imageView }

    override init(frame: CGRect) {
        super.init(frame: frame)

        imageView.layer.cornerRadius = 20

        let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .title3)
        titleLabel.font = UIFont(descriptor: descriptor.withSymbolicTraits(.traitBold) ?? descriptor, size: 0)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0

        subtitleLabel.font = .preferredFont(forTextStyle: .subheadline)
        subtitleLabel.adjustsFontForContentSizeCategory = true
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.numberOfLines = 0

        targetImageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .medium)
        targetImageView.tintColor = .tertiaryLabel
        targetImageView.setContentHuggingPriority(.required, for: .horizontal)
        targetImageView.setContentCompressionResistancePriority(.required, for: .horizontal)

        let text = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        text.axis = .vertical
        text.spacing = 2

        let row = UIStackView(arrangedSubviews: [text, targetImageView])
        row.alignment = .center
        row.spacing = 12

        isAccessibilityElement = true

        for view in [imageView, row] {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
        }

        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),

            row.topAnchor.constraint(equalTo: imageView.bottomAnchor, constant: 10),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with banner: NewsBanner) {
        setAspectRatio(banner.image?.aspectRatio ?? 16.0 / 9.0)
        imageView.load(banner.image?.url, width: 1_000)

        titleLabel.text = banner.title
        subtitleLabel.text = banner.subtitle
        subtitleLabel.isHidden = banner.subtitle?.isEmpty != false

        let symbol: String? = switch banner.target {
            case .url: "arrow.up.right"
            case .post, .page: "chevron.forward"
            case nil: nil
        }
        targetImageView.image = symbol.flatMap { UIImage(systemName: $0) }
        targetImageView.isHidden = symbol == nil
        isTappable = banner.target != nil

        accessibilityLabel = [banner.image?.alt, banner.title, banner.subtitle]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        accessibilityTraits = isTappable ? .button : .staticText
        setNeedsUpdateConfiguration()
    }

    private func setAspectRatio(_ ratio: CGFloat) {
        guard ratio.isFinite, ratio > 0, aspectConstraint?.multiplier != 1 / ratio else { return }
        aspectConstraint?.isActive = false
        let constraint = imageView.heightAnchor.constraint(equalTo: imageView.widthAnchor, multiplier: 1 / ratio)
        // The cell has no height until it is measured.
        constraint.priority = .required - 1
        constraint.isActive = true
        aspectConstraint = constraint
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        contentView.alpha = isTappable && state.isHighlighted ? 0.6 : 1
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}
