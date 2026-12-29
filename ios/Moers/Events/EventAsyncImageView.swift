//
//  EventAsyncImageView.swift
//  Moers
//
//  Created by Codex on 28.06.26.
//

import UIKit
import Nuke

final class EventAsyncImageView: UIImageView {
    private var imageTask: ImageTask?
    private var representedURL: URL?

    func setImage(url: URL?) {
        if url == representedURL, image != nil { return }
        representedURL = url
        imageTask?.cancel()
        image = nil

        guard let url else {
            showPlaceholder()
            return
        }

        backgroundColor = .secondarySystemFill

        imageTask = ImagePipeline.shared.loadImage(with: url) { [weak self] result in
            DispatchQueue.main.async {
                guard let self, self.representedURL == url else { return }

                switch result {
                case .success(let response):
                    self.contentMode = .scaleAspectFill
                    self.image = response.image
                    self.backgroundColor = .secondarySystemBackground
                case .failure:
                    self.showPlaceholder()
                }
            }
        }
    }

    private func showPlaceholder() {
        backgroundColor = .secondarySystemFill
        tintColor = .secondaryLabel
        contentMode = .center
        image = UIImage(systemName: "photo", withConfiguration: UIImage.SymbolConfiguration(textStyle: .largeTitle))
    }

    func cancelImageLoad() {
        representedURL = nil
        imageTask?.cancel()
        imageTask = nil
    }
    nonisolated deinit {
        imageTask?.cancel()
    }

}
