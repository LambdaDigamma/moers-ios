# City Events behavior

Scope: City Events, shared event decoding and display, and the concrete defects in the review of `feature/city-events-redesign`. The fixes preserve the stable City tab root and Festival's adaptive navigation.

## Loading and recovery

The City index uses pages of 30 events. It displays the first page as soon as it arrives, then loads at most three later pages at once. Results use page order and keep the first occurrence of each event ID. A failed later page returns a partial-load error. It does not return a successful collection that could replace all repository rows with incomplete data.

The City controller keeps successful pages and existing rows while it shows a retry action. Retry and pull-to-refresh start a new load. A complete response replaces the displayed collection. A calendar-day change, or activation of the owning scene after midnight, refreshes data and date sections. The Festival `withPages: true` request still uses its single `content` endpoint.

```mermaid
flowchart TD
    Start[Load or refresh] --> First[Request City page 1]
    First --> Display[Display successful events]
    First --> Pages[Request remaining pages: at most 3 at once]
    Pages --> Merge[Order by page and remove duplicate IDs]
    Merge --> Display
    Pages --> Complete{All pages succeeded?}
    Complete -->|Yes| Success[Return complete collection]
    Success --> Replace[Replace displayed or stored rows]
    Complete -->|No| Error[Throw partial-load error]
    Error --> Warning[Keep rows and show retry]
    Warning --> Start
```

## Search, filters, and dates

The overview starts with quick filters. Spotlight shows up to six different photos in date order. When several dates use the same poster, the first date appears in Spotlight. All dates remain in the calendar. A photo opens the same detail as its calendar row. The calendar includes events without photos. It groups events by Today, Tomorrow, Upcoming and then by month and year. An event with a hidden date stays in More Events. Its section title does not reveal the date. Search and filters hide Spotlight so each match appears once.

```mermaid
flowchart TD
    Data[Loaded events] --> Visible[Apply date, search and filters]
    Visible -->|No criteria| Photos[Spotlight with up to six different photos]
    Visible --> Calendar[Calendar in date order]
    Calendar --> Near[Today, Tomorrow and Upcoming]
    Calendar --> Months[Later dates by month and year]
    Calendar --> Hidden[More Events for hidden dates]
    Photos --> Detail[Event detail]
    Near --> Detail
    Months --> Detail
    Hidden --> Detail
```

Selecting a search result stores the selected event, dismisses search, and opens the detail after dismissal ends. Selection during a dismissal also waits. The query remains available when the person returns to the list. Search uses the same text normalizer for event fields and query terms.

Each snapshot updates retained chips and visible section-header counts. A chip exposes its selected state to accessibility. Events without a start date, and events that do not overlap today or a future day, do not suppress the empty state. An event that ends exactly at midnight does not enter the following day. Filters and date sections accept a calendar and clock for tests.

Structured `isOnline` data takes precedence over a conflicting `offline` string. Explicit hybrid attendance remains hybrid. The Free control is available only when the loaded data includes structured free/paid status. Text such as a teaser is not sufficient price data.

List and detail use one locale-aware date and address formatter. It does not append the city when the address already ends with that city. An explicit editorial subtitle remains visible; a teaser that repeats the description opening is hidden. Festival's legacy stream detail opts into its venue, date, and ticket subtitle and supplies a website action.

## Text size and safe areas

The collection view fills all four edges of its parent. UIKit adjusts the scrolling content for the safe area and the bars. Quick filters and photos scroll horizontally. The calendar uses two columns when at least 760 points are available. At accessibility text sizes, all sections use one vertical column. The date moves into the text, and Spotlight hides the photo. The title and venue can wrap. The list omits the date in the time range when a calendar badge already shows it. An identical start and end time appears only once in the list and detail.

Shared event detail uses platform-appropriate background colours on tvOS. The iOS colours stay the same. Inclusive date checks compare reference-date intervals, preserving the same boundaries while avoiding missing weak operator symbols on pre-release iOS 27.2 runtimes.

## Other review corrections

- Optional coordinates accept numeric strings and ignore invalid values. An unknown optional schedule mode does not reject an event. Required identifiers and names remain strict.
- Event tests cover encoding and record mapping. Existing record columns retain lifecycle timestamps; no database schema change is required.
- Localized text uses complete sentences and English keys. URLs stay outside translation keys. Ticket and fuel amounts use EUR currency formatting.
- Rubbish street migration retains the saved reminder minute and applies the existing default time when a value is absent.
- Festival saved-schedule content uses separate leading and trailing safe-area guides.
- App lockfiles retain the baseline dependency versions, except BulletinBoard `6.2.0`, which both projects already require. This removes the unrelated version increases from the review and corrects the invalid `6.1.1` pins.
- Git no longer tracks the generated fastlane report. The local report is preserved and ignored.

## Branch decisions retained

The City tab root is intentional. [RESIZABILITY.md](RESIZABILITY.md) describes its state-retention behavior and earlier checks. Festival's app, widget, and embedded watch app share one build number to satisfy bundle validation. Availability cleanup removes checks below each target's deployment floor; checks above that floor remain. These decisions are separate from the Events defect fixes. The earlier documents now distinguish historical checks from current behavior.

## Validation

Checked on 6 October 2026 with Xcode 27.1 beta and an iPhone 18 Pro simulator running iOS 27.2. Both apps build. The focused Swift tests use frozen package resolution (`-disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile`).

| Check | Result |
| --- | --- |
| Events decoding, presentation, record mapping, service endpoints, pagination, partial failure, and cancellation | 30 tests pass. |
| City filter logic, chip/header state, empty state, retry, midnight reload, dismissal sequencing, and migration reminders | 13 tests pass. |
| Festival event layout, changing asymmetric safe areas, and ticket prices | 8 tests pass. |
| Localization checker fixtures | 4 tests pass. |
| Compiler extraction and catalog ownership for the built app and package targets | Pass. |
| SwiftLint for 44 changed or new Swift files | No errors. Existing style and size warnings remain. |
| Source whitespace check | Pass. |

The City device check confirms that Today shows a selected chip and correct counts. An active `Stadtarchiv` search shows one result with count 1. One tap opens the correct detail; one Back tap retains the query and result. Date and venue agree between list and detail. The intro appears once, the website action uses `Open Website`, Free is absent without structured price data, and Online returns online events.

Local evidence: [active search](/Users/lennart/.codex/visualizations/2026/10/05/01a10de0-1afa-7843-bacf-770f6a56b8fd/events-review-active-search.png), [detail](/Users/lennart/.codex/visualizations/2026/10/05/01a10de0-1afa-7843-bacf-770f6a56b8fd/events-review-detail.png), and [return to results](/Users/lennart/.codex/visualizations/2026/10/05/01a10de0-1afa-7843-bacf-770f6a56b8fd/events-review-back.png). Matching hierarchy files are stored beside the images.

The Festival Favorites empty state also passes the portrait and landscape check. In landscape, its content starts at x = 62 and has width 750 within an 874-point screen, so it clears both horizontal safe areas. No favorites existed; populated rows were not exercised. The asymmetric-inset unit test checks the content stack independently. [Landscape evidence](/Users/lennart/.codex/visualizations/2026/10/05/01a10de0-1afa-7843-bacf-770f6a56b8fd/events-review-festival-saved-landscape.png).

A separate course-description spacing issue found during the device check is recorded in [PAPERCUTS.md](../../../PAPERCUTS.md). The description publisher and text-view assignment are unchanged by these fixes. The full test suite, older runtimes, and release workflows were not run for this review fix.

## Integration validation, 24 October 2026

The Events branch now includes the reviewed master fixes, native map search, and the Festival license layout correction. Checks use Xcode 27.2 RC, frozen package resolution, and signing-disabled simulator builds.

| Check | Result |
| --- | --- |
| City filters, loading, presentation, adaptive layout, fonts, map sheet, draft state, and settings | 47 tests pass. |
| English and German navigation, tab labels, and rotation | 4 UI tests pass. |
| Shared Events endpoints, decoding, mapping, pagination, recovery, Feeds, Map, and EFA | 49 tests pass. |
| Shared event dates, view models, and favorites | 28 tests pass; 10 existing subtitle tests skip because their locale guard misreads an English locale identifier. |
| Festival event detail, fallback URLs, licenses, map drawer, and venue callbacks | 17 tests pass. |
| City and Festival iOS simulator builds; Festival tvOS simulator build | Pass. |

The city and navigation tests pass on the iPhone 17 runtime that exposed the missing inclusive Date operator. Phone and wide iPad checks confirm Events search, filters, detail navigation, accessibility text, map search and Back, and state retention across tabs. A fresh launch at the largest accessibility text size has the correct layout.

Changing system text size while Events is open can leave the native search bar at its previous height. This issue and the locale-test skips have reproduction details in [PAPERCUTS.md](../../../PAPERCUTS.md). Targeted lint still reports the existing four-member tuple in `EventViewModel.time`; that declaration is unchanged. The integration commits pass the source whitespace check. The full test suite and release workflows were not run.
