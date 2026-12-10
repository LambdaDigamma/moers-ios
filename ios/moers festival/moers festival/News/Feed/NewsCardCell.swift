//
//  NewsCardCell.swift
//  moers festival
//

import UIKit

/// A picture with a title below it. Used for the large story cards and for clips,
/// which play in place inside the picture.
final class NewsCardCell: UICollectionViewCell {

    enum Style {
        case story
        case clip

        var titleLines: Int { self == .story ? 3 : 2 }

        /// Height of the picture relative to its width. Instagram pictures are 4:5 and often
        /// carry lettering, so stories show them uncropped. Clips are upright 9:16 reels.
        var mediaAspect: CGFloat { self == .story ? 5.0 / 4.0 : 16.0 / 9.0 }

        func titleFont(compatibleWith traits: UITraitCollection?) -> UIFont {
            let style: UIFont.TextStyle = self == .story ? .title3 : .subheadline
            let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: style, compatibleWith: traits)
            return UIFont(descriptor: descriptor.withSymbolicTraits(.traitBold) ?? descriptor, size: 0)
        }
    }

    private static let metaTopSpacing: CGFloat = 10
    private static let titleTopSpacing: CGFloat = 2

    /// The height the text below the picture needs. Cards scroll sideways in a row of fixed
    /// height, so the layout reserves room for the full number of title lines.
    static func textHeight(style: Style, compatibleWith traits: UITraitCollection) -> CGFloat {
        let meta = UIFont.preferredFont(forTextStyle: .footnote, compatibleWith: traits)
        let title = style.titleFont(compatibleWith: traits)
        return metaTopSpacing + meta.lineHeight + titleTopSpacing + title.lineHeight * CGFloat(style.titleLines)
    }

    let playerView = NewsPlayerView()

    private let mediaView = UIView()
    private let imageView = NewsImageView(frame: .zero)
    private let badge = UIButton(configuration: .filled())
    private let metaLabel = UILabel()
    private let titleLabel = UILabel()
    private lazy var aspectConstraints: [Style: NSLayoutConstraint] = [
        .story: mediaView.heightAnchor.constraint(equalTo: mediaView.widthAnchor, multiplier: Style.story.mediaAspect),
        .clip: mediaView.heightAnchor.constraint(equalTo: mediaView.widthAnchor, multiplier: Style.clip.mediaAspect)
    ]

    /// The picture, as the source of a zoom transition.
    var thumbnailView: NewsImageView { imageView }

    override init(frame: CGRect) {
        super.init(frame: frame)

        mediaView.clipsToBounds = true
        mediaView.layer.cornerRadius = 20
        mediaView.layer.cornerCurve = .continuous
        imageView.layer.cornerRadius = mediaView.layer.cornerRadius

        badge.isUserInteractionEnabled = false
        badge.configuration?.image = UIImage(systemName: "play.fill")
        badge.configuration?.imagePadding = 4
        badge.configuration?.buttonSize = .mini
        badge.configuration?.cornerStyle = .capsule
        badge.configuration?.baseBackgroundColor = .black.withAlphaComponent(0.55)
        badge.configuration?.baseForegroundColor = .white

        metaLabel.font = .preferredFont(forTextStyle: .footnote)
        metaLabel.adjustsFontForContentSizeCategory = true
        metaLabel.textColor = .secondaryLabel

        titleLabel.textColor = .label

        isAccessibilityElement = true
        accessibilityTraits = .button

        for view in [imageView, playerView, badge] {
            view.translatesAutoresizingMaskIntoConstraints = false
            mediaView.addSubview(view)
        }
        for view in [mediaView, metaLabel, titleLabel] {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
        }

        NSLayoutConstraint.activate([
            mediaView.topAnchor.constraint(equalTo: contentView.topAnchor),
            mediaView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            mediaView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),

            imageView.topAnchor.constraint(equalTo: mediaView.topAnchor),
            imageView.leadingAnchor.constraint(equalTo: mediaView.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: mediaView.trailingAnchor),
            imageView.bottomAnchor.constraint(equalTo: mediaView.bottomAnchor),

            playerView.topAnchor.constraint(equalTo: mediaView.topAnchor),
            playerView.leadingAnchor.constraint(equalTo: mediaView.leadingAnchor),
            playerView.trailingAnchor.constraint(equalTo: mediaView.trailingAnchor),
            playerView.bottomAnchor.constraint(equalTo: mediaView.bottomAnchor),

            badge.leadingAnchor.constraint(equalTo: mediaView.leadingAnchor, constant: 10),
            badge.bottomAnchor.constraint(equalTo: mediaView.bottomAnchor, constant: -10),

            metaLabel.topAnchor.constraint(equalTo: mediaView.bottomAnchor, constant: Self.metaTopSpacing),
            metaLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4),
            metaLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),

            titleLabel.topAnchor.constraint(equalTo: metaLabel.bottomAnchor, constant: Self.titleTopSpacing),
            titleLabel.leadingAnchor.constraint(equalTo: metaLabel.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: metaLabel.trailingAnchor),
            titleLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with item: NewsItem, style: Style) {
        aspectConstraints[style == .story ? .clip : .story]?.isActive = false
        aspectConstraints[style]?.isActive = true
        imageView.contentMode = style == .story ? .scaleAspectFit : .scaleAspectFill
        imageView.load(item.video?.posterURL ?? item.image?.url, width: style == .story ? 400 : 220)

        badge.isHidden = item.video == nil
        badge.configuration?.title = item.durationText

        metaLabel.text = item.metaText
        titleLabel.text = item.title
        titleLabel.font = style.titleFont(compatibleWith: traitCollection)
        titleLabel.numberOfLines = style.titleLines

        accessibilityLabel = item.accessibilityText
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        contentView.alpha = state.isHighlighted ? 0.6 : 1
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}
