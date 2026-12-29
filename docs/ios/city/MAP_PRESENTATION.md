# Map presentation

The Map tab keeps its map and search controller alive. On an iPhone with a horizontal bottom tab bar, the sheet extends behind the bar. Its controls stay above the tabs. The map keeps the side tabs on iPhone Duo and the top tabs on iPad clear. On iOS 27 and later, UIKit places the search sheet at the leading edge of a regular-width map or a compact-height map at least 640 points wide. Earlier versions use the primary column beside the map. A place or a group of pins opens in its own UIKit sheet. Neither one pushes a page onto the search controller.

```mermaid
flowchart TD
    Map[Map tab] --> Size{Available space}
    Size -->|Narrow| Sheet[Persistent search sheet]
    Size -->|Wide on iOS 27 and later| Leading[Leading search sheet]
    Size -->|Regular before iOS 27| Sidebar[Search column beside map]
    Map --> Tabs{Horizontal bottom tabs on iPhone?}
    Tabs -->|Yes| Under[Extend sheet under tabs and reserve space for controls]
    Tabs -->|No| Clear[Keep the sheet within the map's safe edges]
    Leading --> Search
    Sheet --> Search[Retained search field and results]
    Sidebar --> Search
    Search -->|Type or select category| Results[Filter by name and every selected token]
    Results -->|Select place| Place[Independent place sheet]
    Map -->|Select pin| Place
    Map -->|Select group| Group[Independent group sheet]
    Group -->|Select member| Place
    Place -->|View camera| Panorama[Full-screen panorama]
    Panorama -->|Close| Place
    Place -->|Close or swipe| Source{Opened from a group?}
    Source -->|Yes| Group
    Source -->|No| Search
    Group -->|Close or swipe| Search
    Map -->|Leave tab| Suspend[Dismiss sheets from top to bottom]
    Suspend -->|Return| Restore[Restore the same controllers and visible sheet]
```

Search uses compact, medium and large detents. The compact sheet shows one search row. The space above the field also sets the gap below it. Tapping the field expands the sheet. Reducing the height hides the categories and results, ends editing and retains the query and tokens. The sheet does not dim the map. Users can pan the map, tap a pin and change tabs while the sheet is open. UIKit manages the grabber, scrolling and resizing.

Each sheet has its own presentation context inside the Map tab. UIKit draws the tab bar above this context. On phones with bottom tabs, the sheet extends to the bottom of the map. On iOS 26 and later, a very short sheet can float behind the tabs. The compact search sheet keeps the minimum height for an attached sheet and reduces the bottom inset by the excess height. Expanding search or opening another sheet restores the full inset. The other layouts use the safe bottom edge of the map. The map fills its view. Touches outside the sheet reach MapKit. A covered context hides its content and grabber from VoiceOver. Closing a place clears the selected pin and reveals the same search results or group. Each place has its own navigation controller for actions such as editing an entry. It has a Close button and no Back link to search.

The search bar fills the navigation title row within its side margins. On iPhone Duo, the presentation area already excludes the side tabs. The search bar and results exclude that space only once. UIKit manages the field and the Close button while search is active. The collection view uses automatic scroll insets and the keyboard layout guide. Horizontal category buttons switch to vertical rows at accessibility text sizes.

The persistent content page owns a standard search controller. It does not subclass `UISearchController`. This follows Apple's documented iOS pattern: install the controller's search bar in the content page, then update that page's results with `searchResultsUpdater`. A nil `searchResultsController` keeps results in the same page. Apple documents subclassing for a custom search bar, which this page does not need. Apple's Maps guide describes a search field at the top of a resizable card. Live Maps checks on iOS 27.2 confirmed that the field returns after two search Close cycles and after closing a place card. Its accessibility hierarchy reports a navigation bar and search field, but does not establish their controller classes.

Category buttons insert native search tokens. Each new suggestion must match at least one place with the active categories. Text filters place names. An exact name comes before substring matches. If there are no direct matches, the search accepts spelling errors. Cancel clears the text and tokens. The results list uses system labels and colored symbols. Fuel stations show the street and opening status. The distance appears when a user location is available. The service's distance from the city center does not represent that distance.

The compact place card uses a two-line `UINavigationItem.titleView` between Share and Close. The title and subtitle move into the scrolling header when the bar is vertical, the text needs more room, or the sheet expands to full height. The larger heading then scrolls out of view. The name stays in the navigation bar when the user scrolls past the heading.

## Comparison with Apple Maps

The following observations come from the compiled iOS 27.3 simulator app and its MapsUI framework. They describe this build. The city app uses public UIKit APIs.

| Area | Apple Maps | City Map tab |
| --- | --- | --- |
| Collapsed search | The search controller measures its header and accounts for the lower safe area. | The search field determines the row height. Only phones with a bottom tab bar need the additional space under that row. |
| Side bars | Search updates the trailing action and content insets when the bar moves to the side. | The presentation area already excludes the side tabs. The field and rows use the same side margins within this area. |
| Place name | The header places a custom title between Share and Close. Its visibility changes with the layout and drag progress past medium height. | A two-line title fits between the system buttons. The selected sheet height controls the transition to a larger heading. |
| Standard actions | The grouped row uses a Body symbol above a bold Footnote label. It has 5 points of space between them, 8 points between actions and a 16-point corner radius. | Standard button configurations use these dimensions. The buttons grow with the text size. The row can become a column. |
| Map access | A selected place opens a card above the map. | The map and the city tabs remain interactive. Close restores the previous list and its scroll position. |
| Panorama | The Look Around controller has a full-screen mode and a smaller preview mode. | View opens the selected 360° tour full screen. Close returns to its camera card. |

When checking changes, use the same sheet height, text size and orientation on each device. Compare the usable area above or beside the tabs. Include both short camera cards and places with scrollable content.

## Selection and place actions

The map places the selected pin in the visible area above or beside the sheet. It updates that position after rotation. A selected member can leave its group temporarily. A place sheet shows its name and subtitle at compact height. It has a system Share button that opens the share sheet with the name and an Apple Maps link. Camera sheets expand only as far as the title and the Route and View buttons. View opens the panorama full screen above the map and tabs. The viewer shows progress while it loads the page. A network error makes the Refresh button available. Close restores the same camera card. The viewer uses the [tour provider’s HTTPS address](https://github.com/noelsch/360Moers) with the panorama ID from its camera feed. Other places open at medium height and can expand to show all information sections. The compact title grows when the user expands a place. A driving time replaces the Route label when MapKit returns an estimate. VoiceOver keeps the action name and reads the time as its value. A short landscape window uses the full height of the side sheet to fit the actions. Users can expand the sheet for phone, website and information actions when available. The card uses the same address, opening hours, fuel prices, contacts, tags and update data as before. A change of tab or width retains the search criteria and the place selection.

The festival map keeps its existing UIKit sheet flow. CityOS no longer exports or builds the removed drawer framework. Its source and city app license records were removed.

References include [Apple's navigation title view](https://developer.apple.com/documentation/uikit/uinavigationitem/titleview), [Apple's sheet presentation API](https://developer.apple.com/documentation/uikit/uisheetpresentationcontroller), [search controller composition](https://developer.apple.com/documentation/uikit/uisearchcontroller), [search bar placement and subclassing](https://developer.apple.com/documentation/uikit/uisearchcontroller/searchbar), [Maps search card](https://support.apple.com/guide/iphone/search-for-places-iph1df24639/ios), [search tokens](https://developer.apple.com/documentation/uikit/uisearchtextfield), and [native list content](https://developer.apple.com/documentation/uikit/uilistcontentconfiguration).

Focused app-hosted checks in `Moers Unit Tests/MapSheetPresentationTests` cover automatic search presentation, shrinking active search above the tab bar, detents, search focus, separate group and place sheets, pin placement, Close, suspension and return, width changes, map spacing, compact details, asymmetric safe areas, search tokens, place actions, and controller release. Sheet transition tests need the app host because the package test runner has no active app scene. `MapFeatureTests` checks the package forms and search controller lifetime. Simulator interaction checks cover search, details, map panning, and tabs.
