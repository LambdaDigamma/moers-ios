//
//  NewsImageView.swift
//  moers festival
//

import UIKit
import Nuke

/// An image view that loads a remote picture, scaled down to the width it is shown at.
final class NewsImageView: UIImageView {

    private(set) var url: URL?
    private var task: Task<Void, Never>?

    /// Called on the main actor when a picture arrives, with its size in pixels.
    var onLoad: ((CGSize) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentMode = .scaleAspectFill
        clipsToBounds = true
        backgroundColor = .secondarySystemFill
        layer.cornerCurve = .continuous
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Shows the picture at `url`. `width` is the largest width in points the view is drawn at.
    func load(_ url: URL?, width: CGFloat, placeholder: UIImage? = nil) {
        guard url != self.url else { return }
        self.url = url
        task?.cancel()
        task = nil
        image = placeholder

        guard let url else { return }
        let request = ImageRequest(url: url, processors: [.resize(width: width)])

        if let cached = ImagePipeline.shared.cache.cachedImage(for: request)?.image {
            show(cached)
            return
        }

        task = Task { [weak self] in
            guard let loaded = try? await ImagePipeline.shared.image(for: request),
                  let self, !Task.isCancelled, self.url == url else { return }
            show(loaded)
        }
    }

    private func show(_ image: UIImage) {
        self.image = image
        onLoad?(CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale))
    }

    nonisolated deinit {
        task?.cancel()
    }

}
