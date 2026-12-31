# City public transport

## Plan a trip

The two stops and the controls below them scroll with the departure boards. Tap a field to choose a stop or address. The list shows saved stops first and removes duplicates from recent searches and suggestions. Touch and hold a field to select a saved stop or clear the field. The swap button appears when either field has a value.

Search asks only for missing stops. If both are missing, the two steps share a sheet. Back returns to the first step. Closing the sheet leaves the original fields unchanged.

```mermaid
flowchart LR
    Search --> Fields{Missing stops}
    Fields -->|Both| Start[Choose start]
    Start --> End[Choose destination]
    End -->|Back| Start
    End -->|Select| Results[Show connections]
    Fields -->|One| Pick[Choose missing stop]
    Pick --> Results
    Fields -->|None| Results
```

The clock offers departures now, in 15 minutes or in 30 minutes. Use the date picker for a specific departure or arrival. Resetting route options on the overview keeps the chosen time. The results palette keeps time and route options together.

## Departures

A separate Pinned section appears when the user pins a trip. Each saved stop has its own board. The overview uses neutral system colors for the stops, line badges and controls. Yellow identifies Search. Delays and cancellations keep their warning color. Full departure lists, routes and maps use the transport mode colors.

The planner starts with Moers Bahnhof until the user saves or removes a board. Each board shows up to three departures. Select a stop name for the full board. Select a departure for its stops and map. The stop menu also sets the origin or destination. Each stop has its own line filter. An empty filter shows all lines.

The app stores stops and line symbols in local preferences. It resolves the symbols against VRR's current line list. The request keeps the service variant and omits the direction and timetable version. For example, both directions of RE42 map to `ddb:90RE4:2:`. A line can run outside the first page of departures. The app asks the departure monitor for selected lines and checks the returned symbols before display.

Visible boards refresh independently on entry, on activation, on pull, and every 45 seconds. If a request fails, the board keeps its last result and shows the previous update time and a retry action. Expired countdowns also disappear from VoiceOver.

## Stops and geometry

```mermaid
flowchart TD
    Board[Select a departure] --> ID{Active trip with a code and scheduled time?}
    ID -->|Yes| Sequence[STOPSEQCOORD from the boarding stop]
    Sequence --> Valid{Usable stops starting at the selected stop?}
    Valid -->|Yes| Calls[Show the timed stops and the path for this trip]
    ID -->|No| Geo[GEOOBJECT for the whole line]
    Valid -->|No| Geo
    Geo --> Full[Label the full line and omit stop times]
    Search[Select a connection] --> Trip[Use the path and legs from the trip response]
    Trip --> Ride[Group each ride with its boarding and arrival stops]
    Ride --> Header[Select the line and destination if notices are available]
    Header --> Info[Show the notices for this ride]
    Ride --> Expand[Select intermediate stops]
    Expand --> Cached{Already loaded?}
    Cached -->|No| Times[TRIPSTOPTIMES from the scheduled departure]
    Times --> Inside[Keep only stops between boarding and alighting]
    Inside --> Toggle[Expand or collapse this ride]
    Cached -->|Yes| Toggle
```

A point on the line map can represent a platform or repeat a station. In the VRR response for RB31 on 31 December 2026, 15 points represented nine stops. Five consecutive entries for Moers Bahnhof had the same ID, coordinates and fields. They had no valid stop times. The data gave no reason for five copies. At Rheinberg Millingen, one entry identified a platform. For bus 929, the two Vluyner Südring points represented different bays. The selected trip used one bay.

The app merges only adjacent entries with the same positive stop ID and the same time. It keeps later visits and separate IDs, including the entrances at Duisburg Hbf. A partial cancellation can end a trip at a station where arrival is still possible.

## Connections

The query uses Berlin time. Leave now takes the current time on every search. VRR can return three trips even when the app requests more. The app shows the first page immediately. If it contains fewer than six trips, the app requests one more page. Departure searches extend forward. Arrival searches extend backward.

Earlier requests an arrival one minute before the earliest expected arrival. Later requests a departure one minute after the last expected departure. The app uses scheduled times when no estimate is available. These requests keep the original query and filters. They add rows to the same list. When the same stops, lines and scheduled departure times occur again, the app updates the trip in place. A failed request keeps the existing rows available for use. A page with no new trips disables its direction until the next search.

The title menu edits either endpoint. The time, earlier and later buttons use the same guarded navigation bar palette as Events. On iOS 26 and later, they use Liquid Glass. Older systems use gray buttons. If space is limited, only the time button keeps its title. VoiceOver still announces both directions. If the private palette is unavailable, the controls appear above the results.

The results show the legs in travel order on one line. The strip gives longer rides more space. When the strip is crowded, it uses the walking symbol and line numbers. It can shorten long service names or show an ellipsis between the first and last rides. VoiceOver reads the full sequence. The heading can abbreviate the transfer count or omit it when space is limited. It keeps delays and cancellations visible. Larger text can move the times and duration onto separate lines.

## Journey details

Each ride starts with the line and destination shown on the vehicle. If the service supplies notices, select that row to open them. The time column and route line connect the boarding stop, intermediate stops and arrival stop. Select the intermediate stops row to show or hide them. The app keeps the stops for the current view and allows a retry after an error.

A change shows the available time beside the route line. A walk between matching arrival and boarding stops appears here with its duration and available distance. Walks at the start or end of the journey stay separate. If the walk takes longer than the available time, the row shows a warning. A change at the same bay or platform requires matching stop, area, platform and transport information with no walk.

The detail map extends behind the system bars. It fits the full track and stop coordinates when the available area changes. Pulling the list extends the map above and below the route at the same scale. Tap the preview or its expand button to open the full map. The map shows A and B at the ends. If a line has a separate boarding stop between the termini, that stop gets B and the terminus gets C. The scope button fits the route again.

A pinned trip stores the route and the time of its response. Opening a saved trip shows that snapshot. Older entries without a route can start a new search.

## Checks

Use the Moers scheme and FullTestPlan with `-only-testing:EFAAPITests -only-testing:EFAUITests`. The Navigation plan contains the planner, options, departures, line filter, connection and map flows under `MoersUITests/TabBarNavigationUITests`. Use a test simulator for checks that save a stop or pin a trip. The live checks require `TEST_RUNNER_RUN_EFA_INTEGRATION_TESTS=1` in the environment of xcodebuild. They use the current VRR timetable.
