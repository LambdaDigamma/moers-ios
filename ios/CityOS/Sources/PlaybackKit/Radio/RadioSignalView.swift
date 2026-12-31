#if os(iOS)
import UIKit

/// A static waveform for the station, independent of the playback state.
final class RadioSignalView: UIView {
    override static var layerClass: AnyClass { CAGradientLayer.self }
    private let waveform = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.colors = [
            UIColor(red: 0.39, green: 0.035, blue: 0.20, alpha: 1).cgColor,
            UIColor(red: 0.70, green: 0.045, blue: 0.22, alpha: 1).cgColor,
            UIColor(red: 0.87, green: 0.14, blue: 0.24, alpha: 1).cgColor
        ]
        gradient.startPoint = CGPoint(x: 0, y: 0.8)
        gradient.endPoint = CGPoint(x: 1, y: 0.15)
        waveform.strokeColor = UIColor.white.withAlphaComponent(0.16).cgColor
        waveform.lineWidth = 3.5
        waveform.lineCap = .round
        layer.addSublayer(waveform)
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard waveform.bounds.size != bounds.size else { return }
        waveform.frame = bounds
        let path = CGMutablePath()
        let strength: [CGFloat] = [3, 5, 3, 7, 10, 4, 9, 15, 20, 9, 25, 16, 8, 12, 9, 22, 38, 17, 26, 13, 30, 20, 7, 16, 8, 5, 9, 6, 12, 16, 6]
        for (index, height) in strength.enumerated() {
            let x = bounds.maxX - CGFloat(index) * 7 - 2
            let length = height * min(bounds.height / 96, 1.4)
            path.move(to: CGPoint(x: x, y: bounds.midY - length))
            path.addLine(to: CGPoint(x: x, y: bounds.midY + length))
        }
        waveform.path = path
    }

    nonisolated deinit {}
}
#endif
