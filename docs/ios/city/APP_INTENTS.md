# Mein Moers on Siri, Shortcuts and Spotlight

## What the app provides

Start in **Other → Siri & Shortcuts**. The page shows spoken examples in English or German. Residents without a waste schedule get a link to Settings. Visitors see a city map example. The selected user type controls which settings are available. On iOS 27.3 or later, **Create Shortcut** opens the editor with [Apple's documented URL](https://support.apple.com/guide/shortcuts/open-create-and-run-a-shortcut-apda283236d7/ios). On earlier versions, the system button opens Shortcuts. In a new shortcut, choose **Edit** if the system shows the description screen. Select **Mein Moers** in the list of apps or search for the app name.

App Shortcuts become available when iOS registers the installed app. There is no phrase recorder or per-action setup. The previous waste shortcut still opens its original screen through the existing user activity. See [Apple’s App Shortcuts guide](https://developer.apple.com/documentation/appintents/app-shortcuts) and [ShortcutsLink](https://developer.apple.com/documentation/appintents/shortcutslink).

**Pickup Schedule** has inline and rectangular Lock Screen layouts. Both show the next collection day and the bins for that day. They use the same [collection days](../../../ios/CityOS/Sources/RubbishFeature/Models/RubbishCollectionDay.swift) as the two waste actions. A day starts at midnight in Moers. The widget includes today and never displays the saved street. Tap the widget to open the schedule. If collection is off or no street is saved, the app opens Settings.

```mermaid
flowchart TD
    S["Shortcuts, Siri or Spotlight"] --> I["Match an action"]
    I --> Q["Resolve an entity ID, a name or a parameter"]
    Q --> D["CityOS services and saved settings"]
    D --> R{"What did the user request?"}
    R -->|Read| V["Return an entity, list, number or location"]
    V --> N["Pass the value to the next action"]
    R -->|Change a favorite| A["Authenticate and set the requested state"]
    A --> F["Refresh event views"]
    R -->|Open or search| C["Select a scene and route through ApplicationCoordinator"]
    C --> U["Show the existing screen"]
    U -->|Complete public event or place response| P["Refresh that Spotlight index"]
    P -->|User opens a result| I
```

## Actions

The Swift types are in [Moers/AppIntents](../../../ios/Moers/AppIntents/). Each operation that returns data can run without opening the app. A separate open action shows the matching screen. The actions declare a [category, search terms and result names](https://developer.apple.com/documentation/appintents/intentdescription). The editor can show names such as News Articles, Web Link and Price per Liter when the next action uses the output.

| Area | Actions in the editor | Result or behavior |
| --- | --- | --- |
| Waste | Get Next Waste Collection · Get Waste Collections | Use the saved street. Filter by type or day. Each result groups all matching bins on one Berlin calendar day. The next collection also has a compact result view. |
| Parking | Find Available Parking · Get Free Parking Spaces · Open Car Park | Return open car parks with space, a count for one car park, or the parking detail. A full car park can return zero. Unavailable occupancy is distinct from zero. |
| Parking meter | Get Parking Timer End Time · Get Saved Parking Location | Read the end time of an active timer. On iOS 26 or later, send its saved pin to a directions action. Neither action starts a timer. |
| Fuel | Find Fuel Prices · Get Fuel Price · Open Fuel Station | Compare open stations or pass the price in euros per liter to a condition. Choose Diesel, Super E5 or Super E10. The default comes from the app. |
| Events | Find City Events · Search Events in Mein Moers · Open City Event · Set Event Favorite · Get Event Calendar File | Filter by day or period, text, free admission and favorites. A specific date takes priority. Show the list or event detail. Setting a favorite is authenticated and repeatable. |
| City map | Find Places in Moers · Get Opening Hours · Show Place on Map · Search City Map · Get 360° Panoramas · Show 360° Panorama on Map | Pass a place or panorama to another action, select its map marker, or show search results. Read the regular hours for a weekday. A blank entry means the hours are unknown. Holiday hours can differ. |
| Transport | Find Transit Stops · Get Departures · Open Departure Board · Find Transit Connections · Show Transit Connections | Choose a stop, restrict the list to saved boards, use the saved line filter, return times and transfers, or open the planner. The planner starts a trip now. The data action also accepts a departure time. |
| News | Get Local News · Open News Article | Filter the current feed by headline or publisher. Open the published web URL. |
| Community radio | Get Community Radio Schedule · Open Broadcast Page | Search by title and return up to eight current and upcoming broadcasts in time order. Open the published program page if available. |
| Navigation | Open Section | Select Today, Waste Collection, Parking, Parking Meter, Fuel Prices, News, Map, Events, Public Transport, Community Radio, Add a Place, Settings, Siri & Shortcuts or About. The entry form stays under user control. |
| Links | Get Web Link | Return an article URL, an event link into Mein Moers or the published website of a place or broadcast. No browser opens. |
| Location | Get Location in Moers | On iOS 26 and later, pass a place, car park, fuel station, event, stop or panorama to a location action. Use the actual coordinates or published address. |

### Example shortcuts

For an automation, expand each intermediate action in the editor. If the action offers **Show When Run**, turn it off to pass the result to the next action without stopping for a dialog. This setting belongs to the individual shortcut. It does not change the app’s spoken responses or remove authentication requirements.

- **Share a headline** — Set Get Local News to one article and turn off Show When Run. Add Get Web Link. Select News Article as the source and use the News Articles variable for the headline. The Web Link result is a URL that you can copy, send or save. To test the workflow without sharing anything, put the Web Link variable after a word in a Text action. Add Show Content. One tap on Run must show the URL without an intermediate headline dialog.
- **Parking alert** — Get Free Parking Spaces for Kastell. If the result is below 10, use Find Available Parking and choose another car park.
- **Return to your car** — Open Section → Parking Meter. Start the timer in the app and save the position. Later, pass Get Saved Parking Location to a directions action.
- **Waste reminder** — Get Next Waste Collection for paper. Take Collection Date, subtract a day and use Add New Reminder. Choose a reminder time in Shortcuts.
- **Evening out** — Find City Events for a date and choose a result. Use Start Time and End Time only if the organizer supplies them. Use the system Calendar action or share the original `.ics` file with Get Event Calendar File. This file action does not write to Calendar.
- **Fuel price check** — Find Fuel Prices with a limit of one. Pass the station to Get Fuel Price with the same grade. Compare the numeric result with a threshold.
- **Travel time** — Find Places in Moers, choose a result and use Get Location in Moers. Pass that location to the system travel time action.

## Entity contracts

Keep the Swift type names, enum raw values, parameter identifiers and entity IDs stable. Saved shortcuts can refer to them. Eight [AppEntity](https://developer.apple.com/documentation/appintents/appentity) types have a default query. A collection query resolves multiple IDs with one load, preserves request order and skips entries that no longer exist. The VRR service has an individual lookup for an unknown stop ID.

| Entity | Durable identifier | Search and exposed values |
| --- | --- | --- |
| `CityEventEntity` | Event ID | Name, summary, venue, organizer, category, day, published start and end, online status, admission, calendar link, organizer website and a link into Mein Moers. Hidden schedules have no dates. A date-only entry has no invented start time. |
| `CityPlaceEntity` | `location:<id>` or `entry:<id>` | Name, address, tags, phone, website, published hours, last update and coordinates. Excludes deleted places and community drafts. |
| `CityPanoramaEntity` | Panorama ID | Name and coordinates. Opening the result selects the existing map annotation. |
| `ParkingAreaEntity` | Parking service ID | Name, opening state, free count, capacity, report time and coordinates. Reports older than 24 hours, inconsistent counts and unknown availability have no free count. |
| `FuelStationEntity` | Tankerkönig station ID | Name, address, opening state, coordinates and valid prices for Diesel, Super E5 and Super E10. A closed station has no current price. |
| `TransitStopEntity` | Numeric VRR station ID | Name, locality and coordinates when available. Prefer saved boards and local suggestions. Search the network by name, and resolve older references by ID. |
| `LocalNewsEntity` | Published article URL | Headline, publication date, publisher if supplied and article URL. Only articles still in the feed resolve. |
| `RadioBroadcastEntity` | Broadcast ID | Title, start, end and website. A show remains available until it ends or leaves the program. |

Three [TransientAppEntity](https://developer.apple.com/documentation/appintents/transientappentity) types carry results between actions. Their values apply to a specific timetable request or household schedule.

| Result | Values available to the next action |
| --- | --- |
| `WasteCollectionEntity` | Local collection date and waste types. The street stays in the app. |
| `TransitDepartureEntity` | Stop, line, direction, scheduled and expected departure, delay in minutes, platform and platform change. An unknown delay has no value. |
| `TransitConnectionEntity` | Origin, destination, estimated departure and arrival, transfers and lines. |

Five small collections use `EnumerableEntityQuery`. Siri can ask for all car parks, fuel stations, panoramas, articles in the current feeds or broadcasts in the active schedule. Shortcuts supplies filters for these collections. The event and place indexes support discovery through Spotlight. A text query looks up stops in the VRR network. The stop picker offers saved boards and local stops when the user has not entered a name. The entities provide display text and transferable representations for system sharing. Articles support URL transfer. Six app enums represent waste type, fuel grade, event period, destination section, link source and location source.

### Freshness and privacy

- The map and Shortcuts both use the [public locations feed](https://moers.app/api/v1/locations). Each published location is read-only. Exclude deleted records, missing coordinates and the zero-coordinate placeholder. If an older server returns HTTP 404, use validated community entries. Source prefixes prevent a shortcut for a location from opening an unrelated community entry with the same number. Keep free-text notes separate from hours for a specific weekday.
- The event and map APIs supply collections. Reuse complete event responses for one minute and place responses for five minutes while a picker resolves names or IDs. Treat an unavailable service separately from a successful empty result.
- Fetch fuel prices for all grades within 10 km of Moers city center. Reuse the response for five minutes in the running service. The query leaves the dashboard’s last location and selected grade intact. Use the [Tankerkönig API rules](https://creativecommons.tankerkoenig.de/) when choosing an automation interval.
- Do not ask for the device location to run a city search. Do not send a private address to Spotlight. Only public locations, validated community entries and published upcoming events go into named indexes. On a successful complete load, replace the updated records and delete IDs missing from that collection. Expire an event at local midnight after its last scheduled day. Do not overwrite an index with partial data, an error or test fixtures.
- The parking timer stays on the device. Its end time requires authentication. The saved pin requires the local device to be unlocked. A pin can remain after the timer expires until the user clears it. These actions read the timer file and never request a new location or index the pin.
- Opening a form never submits it. An automation cannot grant notification or location permission. An action that would interrupt an open form or an alert asks the user to finish that step. Article viewers and searches can close when a new destination replaces them.

## System integration

The deployment target stays at iOS 17. On iOS 27.3, the app declares 33 actions for Shortcuts and two assistant-only actions. The iOS 27.3 Shortcuts editor shows 38 actions. It puts the five Find actions for the enumerable types first. The app supplies eight categories for the other 33 actions. The app target owns the system actions and reuses the CityOS services. New Swift files use the existing synchronized folders. The app registers the ten featured shortcuts at launch. The English and German phrase groups live in [AppShortcuts.xcstrings](../../../ios/Moers/Assets/AppShortcuts.xcstrings). Keep each example on the page in sync with a registered phrase.

| First system version | Integration |
| --- | --- |
| iOS 17 | App Shortcuts, entity pickers, typed results, the waste result view, and [OpenIntent](https://developer.apple.com/documentation/appintents/openintent) routes. Only explicit opens and in-app searches need a window. |
| iOS 17.2 | Open the event or map search with the given term. |
| iOS 18 | Publish event and place records as [Spotlight app entities](https://developer.apple.com/documentation/appintents/making-app-entities-available-in-spotlight). Use an attribute set for each record to support the iOS 17 entity types. |
| iOS 18.4 | Attach entity identifiers to event rows and details, map details and the parking and fuel details opened by actions. The system can use [visible content as context](https://developer.apple.com/documentation/appintents/providing-contextual-cues-to-apple-intelligence-and-siri). |
| iOS 26 | Use the scene selected by the system. Keep the existing foreground window path on older versions. Get Location in Moers accepts six source types and returns a [PlaceDescriptor](https://developer.apple.com/documentation/geotoolbox/placedescriptor). |
| iOS 27 | Identify the indexed records as public, support selective and full reindexing, and supply assistant schema actions for map search and opening a panorama. |
| iOS 27.3 | Expose custom actions as tools and provide [card snippets](https://developer.apple.com/documentation/appintents/presenting-an-entity-as-a-card-snippet) for Siri. The compiler gate keeps SDKs that predate this preview on the App Shortcuts path. |

Apple's [Siri AI Developer Preview guide](https://developer.apple.com/documentation/appintents/bringing-custom-actions-and-content-to-siri) describes a change in discovery. As soon as an app offers a tool, Siri in the preview uses those tools and supported schemas. Keep all featured actions available as tools. Spotlight, the Action button and Shortcuts can still use the featured shortcuts. The app uses availability-gated `ToolIntent` conformances so these same actions still work on older versions. The iOS 27.3 initializer for entity property descriptions has a higher minimum OS than the app. [The compatibility initializers](../../../ios/Moers/AppIntents/EntityProperty+Siri.swift) pass descriptions to the framework when available and keep the same properties on iOS 17. Check the `description` field in the compiled `Metadata.appintents/extract.actionsdata` after changes. The preview requires hardware with Apple Intelligence. Test it again after an SDK update.

Nine entities provide a full-size [card snippet](../../../ios/Moers/AppIntents/Assistant/CityEntitySnippets.swift). For example, a parking result shows the report time, a fuel result shows the available grades and a departure shows a platform change. A card uses only data already in the result. It never starts a request. Compact presentations, stop names and panorama names use `DisplayRepresentation`. The system chooses the presentation. Check the `SnippetRepresentable` entries in the compiled metadata and verify the cards on hardware that supports the Siri AI Developer Preview.

The [system search schema](https://developer.apple.com/documentation/appintents/app-schema-domain-system-and-in-app-search) opens the city map. Direct search actions also let people choose the events list. The assistant-only routes stay out of the action picker. The local place records have free-text hours and incomplete business details. Keep their app-specific model and offer a location value to other apps. Do not invent values for the [Maps place schema](https://developer.apple.com/documentation/appintents/appschema/mapsentity/place).

Event links use [URLRepresentableEntity](https://developer.apple.com/documentation/appintents/urlrepresentableentity) from iOS 18. The [associated domain](https://moers.app/.well-known/apple-app-site-association) covers `https://moers.app/events/<id>`. The app uses that ID to show the matching event. When an event is no longer available, the events overview stays open. The organizer's website is independent of the app link. Calendar attachments in `data:text/calendar` contain the original iCalendar data. The file action returns those bytes only when the start time is public. HTTP calendar links remain available as a separate property.

The radio actions return the schedule and open a published page. Open Section → Community Radio opens the native player and its reminder controls. To create a reminder in Shortcuts, pass the start time to the system reminder action.

For URL automation, use Get Web Link or read the URL property. The display title of a news article is a headline. Parsing that text for links can produce an empty result. The public URL transfer representation also supports sharing with an item provider.

The app donates an open action after a user selects an event, article, place or panorama. An action that opens the same content does not donate a second user selection. Screenshot and test launches skip these donations and Spotlight writes.

## Checks

1. Build the Moers workspace for a dedicated simulator. Use the **Moers** scheme and **FullTestPlan** for CityOS tests. Run `CoreTests/PublicMapLocationTests` and the focused fixture checks in FuelFeatureTests, EFAAPITests and EFAUITests.
2. Select **WidgetsExtension** and its test plan for `CityIntentTests`, `CityIntentIntegrationTests`, `CityEventSharingTests`, `CityTransitConnectionTests` and `CitySpotlightTests` in the Moers Unit Tests target. Check the calendar boundary, absent data, ID resolution, opening hours, location output, repeated favorite changes and the event URL. The Spotlight test uses a separate temporary index and removes its data.
3. For installed-app tests, use the **Moers** scheme and **Navigation** test plan. Run the tests in [TabBarNavigationUITests+AppIntents.swift](../../../ios/MoersUITests/TabBarNavigationUITests+AppIntents.swift). The tests set `MOERS_USE_STATIC_SERVICES=1` for the debug app and pass `-UserDidCompleteSetup YES`. This uses the test services, keeps animations enabled and avoids the need for local fuel and Firebase credentials. The map can still read the public locations feed. In a normal debug launch the sample fuel configuration disables the fuel service. A request for prices reports that the feature is unavailable. The debug app skips Firebase and its push registration if the local Firebase configuration is absent. This allows other actions to start the app in the background. Use the local project configuration for live prices and push notifications. The release build still requires a valid configuration. The [AppIntentsTesting](https://developer.apple.com/documentation/appintentstesting) checks require iOS 27 or later. They use the installed definitions and cross the system boundary. The location check selects Moers Bahnhof, terminates the app, and asks the system for the station coordinates. The app must remain in the background.
4. In the Shortcuts editor, try Show Place on Map with a public location from the picker. Verify the name and address on the opened map sheet. Open Get Location in Moers in the Shortcuts editor. Change the source and verify each of the six entity pickers. This action uses an `AppEnum` and a conditional summary. On iOS 27.3 the union picker showed no options even with all six cases in the compiled metadata.
5. If SimSlim disabled the system services, inspect the test device first. On that device only, use `simslim enable <test-udid> siri,search,com.apple.linkd,widgets` for the disabled services. Restore their prior state after the checks. The Shortcuts action picker needs the link service as well as Siri and search. The Lock Screen needs the widget and wallpaper services.
6. On a device with a configured city app, open Events and Map. Wait for the complete responses. Use Spotlight to find and open one of each. Check the same details in the app. On a supported device, try a spoken request for parking, a follow-up about a visible event, and a collection request before and after street setup. Confirm that an unavailable price or count never becomes zero.

### Run the Siri evaluations on an iPhone

[CitySiriTests](../../../ios/MoersUITests/CitySiriTests.swift) covers the parking area at Kastell, the next collection and an event search. The parking case checks both the entity ID and the selected action. The other cases check the action and, for events, the search string. A read request must not change a favorite or open the parking page.

Use a dedicated iPhone with iOS 27.3 or later and the Siri AI Developer Preview. Enable UI automation and use the same team for the debug app and the UI tests. In Xcode, use the **Screenshots** scheme and the **Screenshots** test plan. That plan includes this suite. The Navigation plan selects only the two navigation test classes. Set the test runner environment variable `MOERS_SIRI_LANGUAGE` to `de` or `en` to match Siri, then run only `MoersUITests/CitySiriTests`. The suite is opt-in. It runs one conversation at a time with the same test data as the simulator tests. In the Xcode test report, check **Evaluations** for completed turns and errors as well as scores. [Apple’s evaluation guide](https://developer.apple.com/documentation/sirievaluations/evaluating-your-apps-integration-with-siri) explains the hardware requirements. The simulator cannot run these evaluations.

On the iOS 27.3 simulator, `ShortcutsLink` opened the general library and its visible label omitted the app name. This is why the page links to the editor on that system. Verify this again when the next SDK ships.
