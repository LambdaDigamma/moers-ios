//
//  NewsArticleCells.swift
//  moers festival
//

import AVFoundation
import UIKit

/// Text of an article: a paragraph run, the headline or a quote. The text can be selected and its links open.
final class NewsTextCell: UICollectionViewCell, UITextViewDelegate {

    // Read-only text is laid out with TextKit 1; it does less work per cell setup.
    private let textView = UITextView(usingTextLayoutManager: false)
    private var openLink: ((URL) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)

        textView.isEditable = false
        textView.isScrollEnabled = false
        textView.backgroundColor = .clear
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        textView.dataDetectorTypes = .link
        textView.linkTextAttributes = [.underlineStyle: NSUnderlineStyle.single.rawValue]
        textView.delegate = self
        textView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(textView)

        NSLayoutConstraint.activate([
            textView.topAnchor.constraint(equalTo: contentView.topAnchor),
            textView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            textView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            textView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(text: NSAttributedString, isHeader: Bool = false, openLink: @escaping (URL) -> Void) {
        textView.attributedText = text
        textView.accessibilityTraits = isHeader ? [.staticText, .header] : .staticText
        self.openLink = openLink
    }

    func textView(_ textView: UITextView, primaryActionFor textItem: UITextItem, defaultAction: UIAction) -> UIAction? {
        guard case .link(let url) = textItem.content else { return defaultAction }
        return UIAction { [weak self] _ in self?.openLink?(url) }
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}

/// A picture of an article, in its own proportions, with an optional caption.
final class NewsPictureCell: UICollectionViewCell {

    private let imageView = NewsImageView(frame: .zero)
    private let captionLabel = UILabel()
    private var aspectConstraint: NSLayoutConstraint?

    override init(frame: CGRect) {
        super.init(frame: frame)

        captionLabel.font = .preferredFont(forTextStyle: .footnote)
        captionLabel.adjustsFontForContentSizeCategory = true
        captionLabel.textColor = .secondaryLabel
        captionLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [imageView, captionLabel])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// - Parameter fills: The picture fills a frame of fixed size, as in a gallery, in place of setting the height of the cell.
    func configure(image: ContentImage, caption: String?, cornerRadius: CGFloat, fills: Bool = false) {
        imageView.layer.cornerRadius = cornerRadius
        imageView.isAccessibilityElement = image.alt != nil
        imageView.accessibilityLabel = image.alt
        captionLabel.text = caption
        captionLabel.isHidden = caption?.isEmpty != false

        aspectConstraint?.isActive = false
        aspectConstraint = nil
        if !fills {
            setAspectRatio(image.aspectRatio ?? 4.0 / 5.0)
        }
        // A picture without a known size takes its proportions once it has loaded.
        imageView.onLoad = fills || image.aspectRatio != nil ? nil : { [weak self] size in
            self?.setAspectRatio(size.width / size.height)
        }
        imageView.load(image.url, width: 700)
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

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}

/// A clip of an article with the system's playback controls.
final class NewsClipCell: UICollectionViewCell {

    private let captionLabel = UILabel()
    private let playerContainer = UIView()
    private var aspectConstraint: NSLayoutConstraint?

    override init(frame: CGRect) {
        super.init(frame: frame)

        captionLabel.font = .preferredFont(forTextStyle: .footnote)
        captionLabel.adjustsFontForContentSizeCategory = true
        captionLabel.textColor = .secondaryLabel
        captionLabel.numberOfLines = 0

        playerContainer.backgroundColor = .black
        playerContainer.clipsToBounds = true
        playerContainer.layer.cornerCurve = .continuous

        let stack = UIStackView(arrangedSubviews: [playerContainer, captionLabel])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// - Parameter playerView: The view of a player view controller that the article screen owns.
    func configure(video: ContentVideo, caption: String?, cornerRadius: CGFloat, playerView: UIView) {
        captionLabel.text = caption
        captionLabel.isHidden = caption?.isEmpty != false
        playerContainer.layer.cornerRadius = cornerRadius

        if playerView.superview !== playerContainer {
            playerContainer.subviews.forEach { $0.removeFromSuperview() }
            playerView.frame = playerContainer.bounds
            playerView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            playerContainer.addSubview(playerView)
        }

        // An upright clip is letterboxed in a frame no taller than 5:4, so it fits a screen.
        let ratio = max(video.aspectRatio ?? 16.0 / 9.0, 4.0 / 5.0)
        aspectConstraint?.isActive = false
        let constraint = playerContainer.heightAnchor.constraint(equalTo: playerContainer.widthAnchor, multiplier: 1 / ratio)
        constraint.priority = .required - 1
        constraint.isActive = true
        aspectConstraint = constraint
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}

/// A link of an article, drawn as a button.
final class NewsLinkCell: UICollectionViewCell {

    private let button = UIButton(configuration: .gray())

    override init(frame: CGRect) {
        super.init(frame: frame)

        button.configuration?.buttonSize = .large
        button.configuration?.image = UIImage(systemName: "arrow.up.right")
        button.configuration?.imagePlacement = .trailing
        button.configuration?.imagePadding = 6
        button.configuration?.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .footnote)
        button.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(button)

        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: contentView.topAnchor),
            button.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            button.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(link: ContentLink, open: @escaping (URL) -> Void) {
        button.configuration?.title = link.title
        button.addAction(UIAction(identifier: .init("news.article.link")) { _ in open(link.url) }, for: .primaryActionTriggered)
    }

    // ARC-only cleanup avoids isolated-deinit back-deployment on older runtimes.
    nonisolated deinit {}

}

/// The photo keeps its proportions. The background fills the area exposed by bars and by pulling.
final class NewsCoverCell: UICollectionViewCell {

    private let imageView = NewsImageView(frame: .zero)
    private var backgroundExtension: UIView?
    private var extensionInsets = UIEdgeInsets.zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = false
        contentView.clipsToBounds = false
        imageView.contentMode = .scaleAspectFit

        if #available(iOS 26.0, *) {
            let backdrop = UIBackgroundExtensionView()
            backdrop.automaticallyPlacesContentView = false
            backdrop.contentView = imageView
            contentView.addSubview(backdrop)
            backgroundExtension = backdrop
        } else {
            contentView.addSubview(imageView)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(image: ContentImage, preview: UIImage?, didLoad: @escaping (UIImage) -> Void) {
        imageView.isAccessibilityElement = image.alt != nil
        imageView.accessibilityLabel = image.alt
        imageView.onLoad = { [weak self] _ in
            guard let self, let photo = imageView.image else { return }
            setNeedsLayout()
            didLoad(photo)
        }
        imageView.load(image.url, width: 700, placeholder: preview)
        setNeedsLayout()
    }

    func extendBackground(by insets: UIEdgeInsets) {
        guard insets != extensionInsets else { return }
        extensionInsets = insets
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let bounds = contentView.bounds
        backgroundExtension?.frame = bounds.inset(by: UIEdgeInsets(
            top: -extensionInsets.top, left: -extensionInsets.left, bottom: 0, right: -extensionInsets.right
        ))
        let photoFrame = imageView.image.map { AVMakeRect(aspectRatio: $0.size, insideRect: bounds) } ?? bounds
        imageView.frame = contentView.convert(photoFrame, to: imageView.superview)
    }

    /// The area of the full photo that lines up with the feed thumbnail at the start of the zoom.
    func alignmentRect(for thumbnail: UIImageView, in view: UIView) -> CGRect? {
        let photo = imageView.convert(imageView.bounds, to: view)
        let source = thumbnail.bounds.size
        guard photo.width > 0, photo.height > 0, source.width > 0, source.height > 0,
              photo.intersects(view.bounds) else { return nil }

        let scale = thumbnail.contentMode == .scaleAspectFit
            ? max(photo.width / source.width, photo.height / source.height)
            : min(photo.width / source.width, photo.height / source.height)
        let size = CGSize(width: source.width * scale, height: source.height * scale)
        return CGRect(x: photo.midX - size.width / 2, y: photo.midY - size.height / 2, width: size.width, height: size.height)
    }

    nonisolated deinit {}
}
