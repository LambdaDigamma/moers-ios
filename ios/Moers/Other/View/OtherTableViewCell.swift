import UIKit

// The legacy Settings table still uses this cell on iOS 17 and 18.
public class OtherTableViewCell: UITableViewCell {
    func applyTheming() {
        textLabel?.textColor = .label
    }

    nonisolated deinit {}
}
