# Mein Moers city apps and API, 29 December 2026

**Hold both releases.** The ENNI calendar is live and updates weekly. [iOS app #108](https://github.com/LambdaDigamma/moers-ios/pull/108) and [Android app #109](https://github.com/LambdaDigamma/moers-ios/pull/109) merged after the calendar replay and simulator or emulator delivery checks. Verify saved streets on a physical upgrade and keep old parking counts off the live displays. For the iOS submission, also complete the [release checks](2026-12-29-mein-moers-release.md#release-gates).

## Test scope

The initial app tests used [0e818057](https://github.com/LambdaDigamma/moers-ios/commit/0e818057533500f1f691b7a68061ae02ef98f13a) with the Android directory changes. [App repository #110](https://github.com/LambdaDigamma/moers-ios/pull/110) later merged those paths. On [1bd0f013](https://github.com/LambdaDigamma/moers-ios/commit/1bd0f0139751799eaa946203ca33b39f3efb3105), both Android debug builds succeeded and all 23 festival API tests and 17 waste tests passed. The counts below describe the initial checks. Do not add the results of overlapping test runs. The first app tests used [2a6b0b4e](https://github.com/LambdaDigamma/moers-web/commit/2a6b0b4e10c5e15cd8df97d190363490b4ac8b21). The production import used [8fc7f286](https://github.com/LambdaDigamma/moers-web/commit/8fc7f286a2b1ad1fc6c64c79a88f15b8ee467acd).

| Test | Result and limit |
| --- | --- |
| iOS | 100 focused German simulator tests passed. These included event filters, favorites, waste, migration, parking, dashboard, onboarding and app updates. The previous English test run overlaps this set. |
| Android | The city debug build and lint completed. Lint reported 62 warnings and 36 hints. All 34 selected module tests passed. Two only check arithmetic. The city app test task had no test sources. |
| Recorded HTTP responses | All 14 responses from 11 operations passed OpenAPI 3.1 checks, including date and URI formats. The requests used the German locale and omitted the version header. The server returned German and version `2026-12-01`. Swift and Kotlin probes used the app code and those response samples. |
| Limits | The later waste checks used real local delivery on an iOS simulator and an Android emulator. Year changes used controlled clocks and real ENNI responses. The [physical iPhone Duo launch](2026-12-29-mein-moers-release.md#physical-device-check) used a signed debug build. Release archives, store upgrades, device widget updates and unattended refresh remain open. |

The iOS client uses ModernNetworking. The Android client uses Retrofit. Both send a language preference. Neither city client pins the API version. Android uses the v1 waste envelope. iOS uses bare v2 arrays. Earlier versions requested streets with the `all` parameter. Both updated clients use the current list for address selection and validation. The server still accepts the old parameters.

## Waste data and reminders

[Backend #107](https://github.com/LambdaDigamma/moers-web/pull/107) imports the complete ENNI CSV export. The first run used an isolated copy of the old calendar. The production API now serves the 2026 and 2027 data. The [public selector](https://abfallkalender.enni.de/) is useful for address checks. The importer reads a separate Open Data directory. Keep its address outside the repository.

The adapted calendar data comes from [ENNI, abfallkalender.enni.de](https://abfallkalender.enni.de/) under [dl-de/by-2-0](https://www.govdata.de/dl-de/by-2-0). ENNI asks for a regular update and for data no older than a month. Show the source and license in both apps. The server supplies source and license links in HTTP headers. The current mobile views do not use those headers. iOS already names ENNI in the help text.

Before the new import, the production v1 and v2 responses agreed with the legacy 2026 CSV on all 995 IDs, names, additions and five route numbers. There were 970 distinct names. Twelve names covered 37 rows. Each of those names had at least two different route assignments. Matching by name alone can send a reminder for the wrong address.

The two new years together contain 986 of the 995 legacy IDs. The new register omits 578, 579, 963, 1026, 1028, 1034, 1036, 1048 and 1051. All nine have `del=1` in the old CSV. ID 1054 also has that flag and has 2027 collections. Do not remove all flagged rows. Twelve additions in the old API data looked like dates. The new data corrects the ranges for IDs 1057, 1058, 1059, 1062, 1063 and 1064. For example, ENNI shows [1–56 on Asberger Straße](https://abfallkalender.enni.de/abholtermine/asberger-strasse/1-56) for ID 1057. The old API returned `Jan 56`. The live entry now reads `1-56`. Check the original file as text before any spreadsheet conversion.

| Public example | Verified calendar behavior and app checks |
| --- | --- |
| [Donaustraße, 225](https://abfallkalender.enni.de/abholtermine/donaustrasse) | The two December collections matched. In January check plastic on 6 and 19, organic on 12 and 26, residual on 14 and 28, and paper on 20. Both organic and green waste are due on 9 March and 16 November. A 1 June organic pickup needs a 31 May reminder. |
| Essenberger Straße [287](https://abfallkalender.enni.de/abholtermine/essenberger-strasse/117-ende118-ende) and [1053](https://abfallkalender.enni.de/abholtermine/essenberger-strasse/1-1152-116) | Both have residual waste on 4 January. Paper is due on 18 January for 287 and 26 January for 1053. Test both sides of the house number boundary. |
| Rheinberger Straße [763](https://abfallkalender.enni.de/abholtermine/rheinberger-strasse/103-367104-310) and [1054](https://abfallkalender.enni.de/abholtermine/rheinberger-strasse/103-367106-310) | The first page had only 30 December 2026 left. The second started on 5 January 2027. Its even range starts at 106. In 2027 number 104 belongs to 762. Its first collections are plastic and residual on 7 January. The 2026 rows for 762 and 763 overlap at 104. Check both residual and paper for 1054 on 13 January. |
| Krefelder Straße [1060](https://abfallkalender.enni.de/abholtermine/krefelder-strasse/1-972-44) and [1061](https://abfallkalender.enni.de/abholtermine/krefelder-strasse/157-ende46-ende) | Old ID 579 included even numbers from 42. The public ranges now assign 42 and 44 to 1060 and start 1061 at 46. A single substitution for 579 cannot resolve both cases. |

### Safe change of year

Before backend #107, the production database had 365 separate dates for each of 2025 and 2026. There were no 2027 dates. With this data, the deployed model still returned 995 current streets and the previous day's pickup for 225 at 00:59:59 in Berlin on 1 January. At 01:00 it returned zero current streets, 995 with `all` and no pickups for 225. The application and database use UTC. This was an isolated clock test in a read-only transaction.

The legacy street command truncates the table before reading the file. It assigns the year of execution. A street ID is the primary key. The legacy date importer inserts rows without a unique constraint on the date. Before backend #107, the pickup query applied one street's routes to all future dates. Importing 2027 dates alone could use old routes. Running the old date import twice can duplicate pickups.

~~~mermaid
flowchart TD
    S["Monday at 03:30 in Berlin"] -->|Read the scheduler secret| A
    A["Read the register and the available years"] --> B["Load routes, district dates and street dates for each year"]
    B --> C["Check IDs, house number ranges, route coverage and dates"]
    C --> D{"Does every derived pickup match the ENNI street calendar?"}
    D -- No --> E["Keep current data and resolve discrepancies"]
    D -- Yes --> F["Apply the changes in one transaction"]
    F --> G["Load the current register in each app"]
    G --> H{"Does the saved selection identify one valid segment?"}
    H -- Yes --> I["Load pickups and replace reminders and widget data"]
    H -- No --> J["Ask for the segment and preserve the previous selection until success"]
    J --> I
~~~

### Import results

| ENNI export | Current streets | Service dates | Matched pickups |
| --- | ---: | ---: | ---: |
| 2026 | 985 | 261 | 92,959 |
| 2027 | 985 | 261 | 91,947 |

The seven files cover 986 IDs. Of the 984 IDs present in both years, 358 change at least one route. Paper changes for 324, plastic for 67, organic for four and green waste for one. No residual route changes. Some streets have more than one change. The importer keeps a private route set for each year. It uses the year of the pickup in Berlin. The public fields still identify the routes for the current year where available.

The first isolated dry run left the 995 legacy streets and 365 dates for 2026 unchanged. Importing the export gave 986 streets and 522 service dates for the two years. A second import and a new HTTPS preview both reported zero changes. All 63 focused Pest tests passed with 567 assertions. They cover invalid input, ownership, a forced write failure and OpenAPI. A separate local test made 1,050 assertions. It compared all 184,906 model results with the ENNI street file. No duplicate or missing pickup remained.

At Berlin midnight on 1 January a separate test called both pickup endpoints for every street ID. It disabled rate limiting in the isolated application. All 1,972 responses matched the source exactly, including the two empty responses for 763. This test passed 3,951 assertions. The 91,947 pickups cover 84,464 street and date combinations. Of these, 7,135 had two types and 174 had three. All three types must remain visible.

A second rehearsal included 365 dates each for 2025 and 2026. A PostgreSQL archive included both tables and their two ID sequences. The test applied the new column and imported both ENNI years. All 365 older rows for 2025 stayed byte-identical. There were 887 total dates after the import. Restoring the previous schema, both tables and both sequences recovered 995 streets and 730 dates. The SHA-256 digest of the ordered rows and sequence states matched the original.

### Production import and future updates

[Deployment 52559458974](https://github.com/LambdaDigamma/moers-web/actions/runs/52559458974/attempts/2) completed on the second attempt at 16:15:01 UTC. The first attempt reported success, although three services had rolled back. Their startup sitemap command queried `annual_tours` before the PHP migration created it. The retry used the existing images after the migration. All five running images and their health checks matched the release before the import.

A private PostgreSQL backup contained `rubbish_streets`, `rubbish_schedule_items` and both ID sequences. Every row and sequence state in its restore stream matched production before and after the migration. The seven input files matched a fresh download. The preview left the backup comparison unchanged. The transaction removed the nine obsolete IDs, retained all 365 original dates for 2025 and installed 522 service dates for 2026 and 2027. The database now contains 887 dates. Separate SHA-256 comparisons of the two registers, two district calendars and two sets of derived pickups matched all six ENNI datasets. Both later previews reported zero differences.

All 40 live checks passed. The [v1 list](https://moers.app/api/v1/rubbish/streets?all) and [v2 list](https://moers.app/api/v2/rubbish/streets?all=1) matched after removal of the envelope. They contain 986 IDs across both years and 985 in the current year. The 12 reference addresses returned 1,040 upcoming pickups per API version. The web groups matched the API for 225, 763, 1054 and 6. The [Donaustraße page](https://moers.app/abfallkalender/225) changed from two to 93 service days. Source and license links appeared in the web pages and API headers. The [sitemap](https://moers.app/sitemap.xml) matched all 985 current IDs. The other 2,500 URLs stayed unchanged.

In a separate read-only production transaction, the clock moved from 23:59:59 on 31 December to 00:00:00 on 1 January in Berlin. Every current ID, name, range, year and route matched the tested lists at both times. The current list changed from 763 to 1054. The paper route for 225 changed from 16 to 17. Its next date changed from 31 December to 6 January. Both snapshots had 985 streets. The production server clock did not change.

**Weekly updates are active.** [Backend #108](https://github.com/LambdaDigamma/moers-web/pull/108) configures one import each Monday at 03:30 in Europe/Berlin. Only the scheduler can read the external Swarm secret. The Laravel configuration cache stores the path. On the first attempt, package downloads delayed the runner setup. I cancelled that job before the Swarm action started. [The retry](https://github.com/LambdaDigamma/moers-web/actions/runs/52567229928/attempts/2) used the same images and finished at 17:01:39 UTC. All five running images matched [40a1ca60](https://github.com/LambdaDigamma/moers-web/commit/40a1ca60d8789de440432af52ed9f9cc3320093d) and passed their health checks.

The production preview retrieved the seven files in 24 seconds. It reported zero changes. I ran only the registered `waste:import-enni` event. It finished in 25 seconds with exit code 0. Both tables, timestamps and sequences were identical before and after the run. All six checksums for streets, district collections and individual pickups matched the exports. The 365 dates for 2025 and the original backup stayed intact. All 37 public checks passed. The sitemap contained exactly the 985 current IDs. The two OpenAPI documents stayed unchanged. Horizon had no new failures or pending jobs. The 132,232 old jobs stayed isolated.

The first regular run after deployment is due on 4 January 2027 at 02:30 UTC. In July the same local time is 01:30 UTC. The schedule prevents overlapping runs. The named test verified execution before the first unattended Monday run. The backend checks covered 81 tests and 641 assertions, including both time offsets and the disabled schedule.

For a manual preview, run `php artisan waste:import-enni --dry-run` in the scheduler. A local `--directory` takes precedence over `ENNI_WASTE_URL_FILE`. The file takes precedence over `ENNI_WASTE_URL`. An unreadable or invalid file stops the import. Keep the two legacy commands out of this workflow. To rotate the source, create a new secret version, update the source name in the production stack and verify the preview and mount before retiring the old version.

### Tests with both city clients

Each client read 24 backend responses from the isolated import. The four lists covered current and all streets on 29 December and at Berlin midnight on 1 January. Twenty pickup responses covered IDs 6, 15, 225, 287, 763, 1053, 1054, 1057, 1060 and 1061 on both dates. The v1 and v2 results agreed on 852 December-snapshot pickups and 841 January-snapshot pickups. Both clients retained all 1,693 pickup rows. The list of all streets kept 763 even when the January pickup list was empty. On 8 March, street 6 has organic, paper and green waste together.

The January replay compared all 986 street IDs in v1 and v2. Both clients read 91,947 pickups for 985 active IDs. They produced the same 84,464 street and date combinations. Of these, 7,309 had more than one type of waste. Both retained every type in the reminder. In December, 763 is valid and 1054 is absent from the current register. In January, 763 must prompt for a new selection. The two clients reject that ID before requesting its dates. A change to the annual route alone keeps the address.

### iOS changes

The [street picker](../../ios/Moers/Common/BulletinBoard/RubbishStreetPickerItem.swift) requires a valid row. It offers Retry if the list is unavailable. It can suggest an exact, unique street without a range. A saved address must match the ID, name and house number range. [AppTabBarController](../../ios/Moers/Common/AppTabBarController.swift) checks the active list on launch, activation and significant time changes. The [widget](../../ios/Widgets/Rubbish/RubbishCollectionProvider.swift) also checks the saved address before it loads dates. If a valid register excludes the address, the app cancels its collection reminders and asks for a new selection. Deferring the choice retains the address and preferred time.

The old date calculation produced 2,984 incorrect reminder dates for 974 street IDs. Of these, 1,425 used a day that did not exist in the requested month. The [new calculation](../../ios/CityOS/Sources/RubbishFeature/Services/RubbishReminderSchedule.swift) uses the complete previous day in Berlin. A 1 June collection now gives a 31 May reminder. The full replay checked all 84,464 day groups in successive batches. These included 2,669 groups on the first day of a month.

[DefaultRubbishService](../../ios/CityOS/Sources/RubbishFeature/Services/DefaultRubbishService.swift) uses at most 60 places for collections and the alert to open the app. It reduces this number when other requests need more than four of the app's 64 budgeted places. It waits for the previous write before checking pending requests. It keeps matching requests and removes only obsolete collection reminders. A failed register refresh keeps the last valid schedule. A saved snapshot for the same address and Berlin day can restore missing requests without a second network call.

On an iPhone 17 Pro simulator with iOS 27.3, the picker preselected reference 763. It accepted the saved range without scrolling. With the app in the background, SpringBoard showed the residual waste reminder at 18:02 Berlin time on 29 December for the collection on 30 December. There was no simulated push or change to the clock.

All 42 focused CityOS tests and 18 city app tests passed. Reopening the reminder picker previously reset 18:02 to 20:00. It now restores the saved hour and minute, with 20:00 as the fallback when both are missing. The two Settings screens and the picker distinguish a saved preference from system permission. A user can save the time when iOS blocks notifications. Permission tests covered denial, an explicit request, return from system settings and preservation of disabled reminders. On a separate German simulator, I denied notifications, saved 18:02 and reopened the picker. It showed 18:02 and a disabled status. After I enabled notifications in iOS, the regular picker and Settings row returned. The address and time stayed the same.

The simulator opened the main Settings screen with both Apple settings links. The app uses `UIApplication.openNotificationSettingsURLString`. I verified the manual route through Apps → Mein Moers → Notifications. Check the link on a physical iPhone before release. SwiftLint found nine existing warnings and no new warnings in the 28 changed Swift files. Both string catalogs passed validation.

#### Native background refresh and fallback

[AppDelegate](../../ios/Moers/AppDelegate.swift) registers the task at launch. Only the city app declares the `fetch` mode and `de.okfn.niederrhein.Moers.rubbish.refresh` in [Info.plist](../../ios/Moers/Config/Info.plist). A background launch leaves the badge and the app opening count unchanged until the first activation. [SceneDelegate](../../ios/Moers/Config/SceneDelegate.swift) updates the request when the scene enters the background. The task needs an enabled calendar, an address, active reminders and notification permission. It never requests permission.

~~~mermaid
flowchart TD
    A["Scene enters the background"] --> B{"Reminders enabled with a street and permission?"}
    B -- No --> C["Cancel the system request"]
    B -- Yes --> D["Request a refresh from the next Berlin day"]
    D --> E{"Does iOS start the task?"}
    E -- Yes --> F["Request the next attempt"]
    F --> G["Validate the saved address and load the calendar"]
    E -- No --> H["Keep the pending local reminders and any opening alert"]
    I["User opens Mein Moers"] --> G
    G -- "Address changed" --> J["Remove old reminders and ask for selection in the app"]
    G -- "Network failure" --> H
    G -- "Current address and dates" --> K["Update the next reminders and wait for the writes"]
    K -- "All dates fit" --> L["Remove the opening alert"]
    K -- "More dates, at least two slots" --> M["Move or keep one alert before the first missing reminder"]
    K -- "One slot" --> N["Keep the next collection"]
    K -- "Write failure" --> O["Keep the prior alert for a retry"]
~~~

[The refresh task](../../ios/Moers/Config/RubbishBackgroundRefresh.swift) requests its next attempt before it fetches data. The [earliest start](https://developer.apple.com/documentation/backgroundtasks/bgtaskrequest/earliestbegindate) is midnight in Berlin on the next day. iOS controls execution and [allows up to 30 seconds](https://developer.apple.com/documentation/backgroundtasks/choosing-background-strategies-for-your-app). Expiration cancels the work. Completion follows the notification writes. Foreground refresh and the local alert work without Background App Refresh.

The app reserves one of the 60 places only if known dates exceed the available places and at least two places are free. The local request `RubbishReminder-refill` asks the user to open Mein Moers one calendar day before the first reminder that did not fit. If that time matches the last collection reminder, the alert follows it one hour later. With one free place the next collection takes priority. With zero places no alert fits. The app cannot detect unpublished dates.

In the 1 January replay, 978 of the 985 active street sections needed an alert. The native code scheduled 58,071 collection reminders across the independent plans. In 257 plans the alert moved by one hour to avoid a simultaneous notification. In a second pass on 1 July all 42,312 remaining reminders fit. These tests assumed no other pending notifications. No test changed the system clock.

On the isolated iOS 27.3 simulator, I selected Abteistraße and 20:00. The system stored 59 collection reminders and one alert. I removed one request and called the refresh handler. The app retrieved the live register and dates. The same 60 identifiers returned with 60 distinct times. The last collection reminder was on 17 August, the alert on 18 August and the first missing reminder on 19 August. A test copy of the alert with a 25-second trigger appeared on the Home Screen. Tapping the banner opened Mein Moers and showed the next collections. The temporary probe is absent from the app and test targets.

The simulator trace showed a request for 23:00 UTC on 29 December, midnight on 30 December in Berlin. The system reported that the scheduler was unavailable on the simulator. After I disabled reminders in the app, the system removed 60 pending requests. On the next transition to the background, the app cancelled its refresh request. It kept the street. The app tests used iOS 27.3. The deployment target stayed at iOS 17. Only the iOS 27 runtime was installed.

No automatic wake was observed. On a physical upgrade, check the pending identifier, launch and expire the task with [Apple's debugger procedure](https://developer.apple.com/documentation/backgroundtasks/starting-and-terminating-tasks-during-development), and verify an unattended run separately. Disable Background App Refresh and check that the local alert remains. Disable waste reminders in the app and check that only its requests disappear. The app tests in `RubbishBackgroundRefreshTests.swift` cover the request and cancellation. The [service tests](../../ios/CityOS/Tests/RubbishFeatureTests/RubbishBackgroundUpdateTests.swift) cover the address, failed writes, retry and removal of the alert.

#### NotificationQueue evaluation

**Use native scheduling for this release.** I compiled [NotificationQueue 2.0.0](https://github.com/Aeastr/NotificationQueue/tree/2.0.0) separately. The test used the package's file journal, a controlled clock, a simulated notification store and actual January responses for IDs 225, 6 and 1054. The app has no new dependency. The [package](https://github.com/Aeastr/NotificationQueue/blob/2.0.0/Package.swift) supports iOS 16 and uses Swift tools 5.10. The city app and CityOS target iOS 17. The core compiled for the iOS 17 simulator. A small Swift 6 client passed type checking with strict concurrency and warnings treated as errors.

| Test | Result |
| --- | --- |
| Donaustraße, 225, at the start of 2027 | The package stored all 91 dates. Its [default policy](https://github.com/Aeastr/NotificationQueue/blob/2.0.0/Sources/NotificationQueue/Scheduling/ReminderPlan.swift) scheduled 59 collection reminders, one alert to open the app and 32 deferred reminders. Disabling the alert gave 60 collection reminders. |
| Offline restart on 1 May | The store still had 31 requests, including the alert. Calling `refresh()` filled the list again. Three dates remained deferred. A second refresh of an unchanged plan required no writes. |
| Invalid or failed request | A replacement batch with one elapsed reminder was rejected. The prior requests stayed in place. After a simulated write failure, the file journal retained the work. A new coordinator recovered with `refresh()`. |
| Other pending requests | With seven other requests, the package scheduled 55 collection reminders and one alert. With 62 it scheduled only the alert. With 63 it reported no capacity. |

I ran a second test with a separate in-memory journal for each of the 985 active streets and no competing requests. On 1 January the package scheduled 58,071 collection reminders and 978 alerts. It deferred 26,393 collection reminders. The earliest deferred reminder was due on 19 August. A simulated `refresh()` on 1 July scheduled all 42,312 remaining collection days. Each street then fit within the available places.

The original native plan used all 60 places for collections. The first missing reminder was on 22 August, or 31 August for Donaustraße. The [updated native plan](#native-background-refresh-and-fallback) uses one place for the alert when the list is too long. Its first missing reminder is now on 19 August, or 30 August for Donaustraße, without a refill. The [integration guide](https://github.com/Aeastr/NotificationQueue/blob/2.0.0/Sources/NotificationQueue/Documentation.docc/Integration/AppIntegration.md) explains why delivery of one alert cannot refill the queue.

Reconsider the package for a shared reminder service if the app needs a persistent record of deferred and failed requests across features. Keep address checks, day grouping, Berlin time and expiry filtering in the app. Migrate the existing `RubbishReminder-` identifiers explicitly. The [Apple adapter](https://github.com/Aeastr/NotificationQueue/blob/2.0.0/Sources/NotificationQueue/Stores/AppleReminderStore.swift) uses a separate prefix and adds the default sound. The city waste reminder sets no sound. The [radio service](../../ios/CityOS/Sources/Core/Radio/RadioService.swift) requests a critical sound. The [parking timer test](../../ios/CityOS/Sources/ParkingFeature/ParkingTimer/ParkingTimerViewModel.swift) sets a time-sensitive interruption level. The package's standard model cannot express all three choices. Test a custom adapter and German alert text before adoption.

### Android changes

The [repository](../../android/modules/rubbish/src/main/java/com/lambdadigamma/rubbish/RubbishRepository.kt) validates the current register. For older selections it checks the saved range against the previous Room data before [replacing the cached street list](../../android/modules/rubbish/src/main/java/com/lambdadigamma/rubbish/RubbishDao.kt). It loads the new pickup list before committing a switch. It saves the complete address, updates widgets and replaces reminder jobs. A failed switch keeps the previous calendar and offers a retry. The worker checks the street ID, confirmation state, reminder preference, date and notification channel before delivery.

All 17 focused tests passed. The city app and waste module built in debug mode. Lint found no errors. An Android 16 emulator delivered a real notification for 763 at 17:46 Berlin time. In the final debug build an offline switch kept 763 and its previous date. A saved 579 required confirmation and left no pickup jobs. Selecting 1060 restored all 93 rows. All 91 pending jobs matched the requested 17:46 on the previous Berlin day within 24 milliseconds. These were scheduled times. Android controls actual delivery.

On the final APK I left general notification access enabled and blocked only the waste channel. The switch turned off and the time row disappeared. The help action opened the channel settings. Enabling the channel restored 17:46 and the same street. All 91 pending jobs and the annual update retained their IDs, payloads and schedule times. The stored preferences were identical across all three states.

The [year change worker](../../android/modules/rubbish/src/main/java/com/lambdadigamma/rubbish/notifications/RubbishYearWorker.kt) was queued for Berlin midnight on 1 January. It needs a network connection. The January replay showed no pickup request or reminder for 763. After explicit selection, 1054 produced 78 reminder days. The physical change of year has yet to occur.

## Events and favorites

Both apps decoded four pages with 112 unique events. The list contained 80 image links and 32 null values. Replacing the image of event 811 with null and restoring it preserved the event. In Android a list with every image set to null retained 112 rows and had no spotlight cards.

[Event 1](https://moers.app/api/v1/events/1) and [event 2](https://moers.app/api/v1/events/2) started in previous years and end in 2035. Both details returned HTTP 200. The public index filters on the start date. Their absence from the index is independent of Horizon.

- iOS with liked IDs 1, 2 and 922 showed only 922. Adding the two detail rows to the test input restored both in Favorites and Today.
- Android with liked IDs 1, 2 and 811 kept all three on a failed second page. A successful refresh replaced the cache and left only 811 visible. The saved IDs remained. A simulated null page body field also removed 30 records. Reject incomplete pages before replacing the list.

Decide whether the public upcoming list should include ongoing records. If it should, cover events that started earlier and still have a valid end date, stable pagination and duplicate prevention. If the list keeps its current meaning, fetch missing favorites by ID and handle withdrawn records. Keep unpublished or removed events out of the result.

## Parking and news

All 14 parking areas decoded. The iOS dashboard decoded nine rows and displayed a warning in the test. The iOS list still treated seven open records with capacity as available for display. Android calculated 1,857 free spaces across eight areas with positive capacity. Both clients discard the sibling `source` object and use a 24-hour check on the newest timestamp. The server returned `outdated` with a six-hour threshold and a last update of 23 October.

Keep locations available. When a reading is unavailable, hide its occupancy, free spaces and percentage. Read `source.status`, `source.notice`, `source.updated_at` and `source.outdated_after_seconds`. Check cached responses again as they age. Test missing values, a real zero, mixed reading ages, `pending`, `ok`, `outdated` and unknown status values. Show a local explanation if a cached response expires without a notice.

Both city clients read the [publisher RSS feed](https://rp-online.de/nrw/staedte/moers/feed.rss) directly. Android parsed 20 distinct items with HTTPS links and valid dates. Keep this path until the [backend feed issues](2026-12-29-mein-moers-release.md#verify-news-and-hourly-commands) are resolved.

## First OpenAPI integration

Start with the three parking operations. Their names are `api.v1.parking-areas.index`, `api.v1.parking-areas.show` and `api.v1.parking-areas.dashboard`. The deployed document references six schemas for this subset. They are `ParkingArea`, `ParkingAreaOccupancy`, `DataSource`, `DataSourceContact`, `Notice` and `Error`. Include referenced parameters, headers and error responses. Keep the existing nested history field `data.past_occupancy.data.data`.

1. Pin the backend commit and the exact bytes of `openapi.yml`. Use a separate operation selection for the city. Preserve the existing Festival document and its generator configuration. Obtain the header value from `info.version`.
2. Run the existing and new service adapters on the same small, fixed, non-personal fixtures. Check dates, locale, missing fields, nulls, pagination, status codes and the cache. Ensure an unknown status cannot lead to a live count. Test the decoder before mapping the result to the app model.
3. Keep generated types inside the networking layer. Preserve the database, saved IDs, widgets and domain models. Enable each endpoint only after the old and new results agree on supported data and the new UI handles unavailable data.
4. Add the module test tasks to the Android distribution checks. [Fastlane](../../android/city/fastlane/Fastfile) currently targets the city app task with no test sources. The internal distribution workflow does not run that lane. Verify Android permission handling and physical notifications separately.

### Generator tests on the current document

An isolated client build selected the three parking and four waste operations and their referenced schemas from the deployed contract. It left the app pin and the published documents unchanged. Both generated clients read all 48 waste samples. A second run read the full 1,972 responses for 2027 and compared v1 data with v2 for all 986 IDs. All 91,947 pickups matched. For parking, the real samples contained 14 areas, nine dashboard areas and one detail record.

| Tool | Failure with the Festival configuration | Verified change for the city client |
| --- | --- | --- |
| Swift OpenAPI Generator 1.14.4 | Generation warned about the null branch of `oneOf` on `DataSource.notice` and `contact`. It omitted both fields. The response still decoded. | For each of these two fields only, expand the referenced object in the local generator input and set its type to `[object, null]`. Preserve its properties and required list. The generated code retained both real objects, matched their original JSON and read explicit nulls. |
| OpenAPI Generator 7.28.0 with Kotlin 2.4.21 | Unformatted numbers generated contextual `BigDecimal` fields. The app JSON decoder had no serializer for that type. | In the selected city operations, map `number` to `kotlin.Double` for coordinate and occupancy values. The test with the app JSON settings read the detail and both lists, including status, notice and contact. Review any new number fields before adding another operation. |

The client tests covered decoding. They did not exercise the generated HTTP transport. Require a test for each field that controls the UI. A successful decode alone did not catch the missing Swift fields. Test missing and null objects, fractional timestamps and future status values. Verify that app adapters turn any unsupported status into an unavailable reading. The Android request uses bare `?all` and iOS uses `?all=1`. Production accepts both. The request validator interpreted an empty value as null. Keep direct tests for these two URLs in addition to the contract test for `?all=true`.

The existing [Festival pin](../../api/openapi-festival.source) matches the document at [ba4519b1](https://github.com/LambdaDigamma/moers-web/commit/ba4519b16ac273fd1568f88a69ab8fe280713e35). Both the pin and deployed document say `2026-12-01`. The deployed document has removed `/v2/festival/news/feed`, `NewsFeed` and `NewsSection`. The old path returned 404 with that version. The other ten paths and 27 schemas matched. Both current Festival app implementations use [the news screen](https://moers.app/api/v2/festival/screens/news), which passed validation against both documents. Update the old generated test and mock when refreshing the pin. Test removed operations explicitly in CI. A matching version string alone did not catch this change.

The heads of app [PR #102](https://github.com/LambdaDigamma/moers-ios/pull/102) and [PR #103](https://github.com/LambdaDigamma/moers-ios/pull/103) are already ancestors of app master. Both were still open against other branches. No additional merge is needed to bring those commits into the city checkout.
