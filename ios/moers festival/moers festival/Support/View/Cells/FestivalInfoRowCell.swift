import UIKit

final class FestivalInfoRowCell: UICollectionViewListCell {
    var separatorInset: CGFloat = 16 {
        didSet {
            separatorLeadingConstraint.constant = separatorInset
            separatorLeadingConstraint.isActive = true
        }
    }

    // Content configuration replaces the initial content view. Create this after it is set.
    private lazy var separatorLeadingConstraint = separatorLayoutGuide.leadingAnchor.constraint(
        equalTo: contentView.leadingAnchor,
        constant: 16
    )

    override init(frame: CGRect) {
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        var background: UIBackgroundConfiguration
        if #available(iOS 18.0, *) {
            background = .listCell()
        } else {
            background = .listGroupedCell()
        }
        background = background.updated(for: state)
        if state.isSelected || state.isHighlighted {
            // Custom content keeps semantic label colors when the row is selected.
            background.backgroundColor = .tertiarySystemFill
            background.backgroundColorTransformer = nil
        }
        backgroundConfiguration = background
    }

    nonisolated deinit {}
}
