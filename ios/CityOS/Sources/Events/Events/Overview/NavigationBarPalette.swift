#if !os(tvOS)
import AppScaffold
import UIKit

// Preserve the public timetable API for the city and festival apps.
public typealias NavigationBarPalette = AppScaffold.NavigationBarPalette

extension UINavigationItem {
    public var timetableBottomPalette: UIView? {
        get { navigationBarPalette }
        set { navigationBarPalette = newValue }
    }
}
#endif
