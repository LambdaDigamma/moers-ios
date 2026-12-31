#if os(iOS)
import Nuke
import UIKit

final class RadioArtwork: UIImageView {
    static let station = UIImage(named: "radio-kw") ?? UIImage(systemName: "radio.fill")!
    private var imageTask: ImageTask?
    private var representedURL: URL?

    init(cornerRadius: CGFloat = 10) {
        super.init(frame: .zero)
        isAccessibilityElement = false
        clipsToBounds = true
        layer.cornerRadius = cornerRadius
        layer.cornerCurve = .continuous
        backgroundColor = .tertiarySystemFill
        tintColor = .secondaryLabel
        preferredSymbolConfiguration = .init(textStyle: .title2)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func display(_ url: URL?, width: CGFloat, station: Bool = false) {
        if representedURL == url, url != nil, image != nil { return }
        cancel()
        contentMode = station ? .scaleAspectFit : .center
        image = station ? Self.station : UIImage(systemName: "waveform")
        backgroundColor = station ? .clear : .tertiarySystemFill
        guard let url else { return }
        representedURL = url
        let request = ImageRequest(url: url, processors: [ImageProcessors.Resize(width: width)])
        imageTask = ImagePipeline.shared.loadImage(with: request) { [weak self] result in
            guard let self, representedURL == url, let response = try? result.get() else { return }
            contentMode = .scaleAspectFill
            image = response.image
        }
    }

    func cancel() {
        imageTask?.cancel()
        imageTask = nil
        representedURL = nil
    }

    nonisolated deinit { imageTask?.cancel() }
}
#endif
