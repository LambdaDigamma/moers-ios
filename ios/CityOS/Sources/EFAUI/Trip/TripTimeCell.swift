import EFAAPI
import UIKit

final class TripTimeCell: UICollectionViewListCell {
    private let mode = UISegmentedControl(items: [
        String(localized: "Now", bundle: .module),
        String(localized: "Departure", bundle: .module),
        String(localized: "Arrival", bundle: .module)
    ])
    private let datePicker = UIDatePicker()
    var changed: ((TripDate?) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = false
        mode.accessibilityIdentifier = "transit.time.mode"
        mode.addTarget(self, action: #selector(update), for: .valueChanged)
        datePicker.accessibilityIdentifier = "transit.time.picker"
        datePicker.datePickerMode = .dateAndTime
        datePicker.timeZone = ITDDateTime.timeZone
        datePicker.preferredDatePickerStyle = .wheels
        datePicker.addTarget(self, action: #selector(update), for: .valueChanged)
        let content = UIStackView.transit([mode, datePicker], spacing: 8)
        contentView.directionalLayoutMargins = .init(top: 12, leading: 8, bottom: 12, trailing: 8)
        contentView.pinTransitContent(content, to: contentView.layoutMarginsGuide)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func apply(_ date: TripDate?, allowsNow: Bool = true) {
        if allowsNow, mode.numberOfSegments == 2 {
            mode.insertSegment(withTitle: String(localized: "Now", bundle: .module), at: 0, animated: false)
        } else if !allowsNow, mode.numberOfSegments == 3 {
            mode.removeSegment(at: 0, animated: false)
        }
        switch date {
        case nil: mode.selectedSegmentIndex = 0
        case .departure: mode.selectedSegmentIndex = allowsNow ? 1 : 0
        case .arrival: mode.selectedSegmentIndex = allowsNow ? 2 : 1
        }
        datePicker.isHidden = date == nil
        datePicker.date = date?.date ?? Date()
    }

    @objc private func update() {
        let index = mode.selectedSegmentIndex + (mode.numberOfSegments == 2 ? 1 : 0)
        if index != 0 && datePicker.isHidden { datePicker.date = Date() }
        datePicker.isHidden = index == 0
        switch index {
        case 1: changed?(.departure(datePicker.date))
        case 2: changed?(.arrival(datePicker.date))
        default: changed?(nil)
        }
    }

    nonisolated deinit {}
}

#Preview("Arrival time", traits: .fixedLayout(width: 350, height: 280)) {
    let cell = TripTimeCell()
    cell.apply(.arrival(.now))
    return cell
}
