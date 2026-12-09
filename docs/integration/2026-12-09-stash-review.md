# Local merge on 9 December 2026

The review covered all 30 entries in the original stash list. For each entry, it compared the saved index and working files with their base commit, the branches in the merge, and the current implementation. The numbers below refer to the list before the merge. The commit IDs identify the snapshots even if their numbers change. All 30 entries remain in the stash list.

| Original stash | Commit | Result |
| ---: | --- | --- |
| 0 | `c3bdc6c4` | The festival stack contains the saved day navigation and all three map drawer constraints. The 30 staged paths and 46 working paths match current or earlier content. |
| 1 | `a791155f` | The working snapshot equals its base. All 16 staged file versions occur in the history of the included branches. Restoring them would undo parts of the day navigation change. |
| 2 | `232dfb43` | Recovered the city privacy and terms links in `95f42119`. The current city apps already implement the event, reminder, and onboarding flows. The Android Gradle migration replaced the earlier source layout. The snapshot retains the experimental Compose example, IDE state, and draft store declarations. |
| 3 | `933d8ee8` | City onboarding already checks the current location authorization, requests access when necessary, and advances to the next page. Later commits include the service and catalog changes. |
| 4 | `6ad129e7` | Recovered festival Android push topic selection, migration of stored subscription state, unsubscribe on language change, and tests in `013a68b1`. |
| 5 | `666181c8` | The snapshot deletes four shared Xcode schemes. The current build and test commands use these schemes. |
| 6 | `1a1c1ada` | The saved IDE module and run configurations occur in branch history. The remaining device-streaming cache is machine-specific. |
| 7 | `75a4f421` | Recovered optional debug update scenarios, update prompt presentation, and tests in `bac299ef`. Normal launches use the configured API. |
| 8 | `56fcff4d` | The current Favorites and Upcoming widgets provide shared favorites, venue filtering, empty states, and timelines using the generated client. This replaces the earlier widget implementation. |
| 9 | `15ba8d2e` | The release draft depends on an absent local changelog action and reads `TAG_NAME` after exporting `tag_name`. The original stash retains the draft. |
| 10 | `82ff9904` | Recovered the watch timetable, day selector, event details, and refresh using the current festival API in `da587097`. The API no longer supplies the old ticket and free-entry flags. Current widgets replace the saved widget code. The reminder prototype registered a service that always returned nil and had no working scheduling flow. |
| 11 | `b3cf423c` | The Android festival timetable already uses the 6 a.m. day boundary. The current Material theme replaces the saved fixed palette and shapes. |
| 12 | `f595c192` | The current map suspends its drawer when users switch tabs. UIKit manages sheet containment and venue detail presentation. |
| 13 | `2dd9804c` | The native compact sheet and the regular-width overlay replace the saved manual drag and resize implementation. |
| 14 | `1c569180` | Recovered the typed empty-favorites hint with stash 15 in `a86c9a8f`. The hint selects the heart icon independently of its translation. |
| 15 | `8461be06` | Recovered the shared hint change in `a86c9a8f`. Current timetable models already support asynchronous reload, live database updates, search and cancellation. The older rewrite would add duplicate observers. |
| 16 | `20bcb5e4` | The current Android build uses newer Gradle, AGP, and Kotlin versions. The remaining changes are IDE settings. |
| 17 | `838fc020` | Restored the city Android parking map in `8b555cbe`. It reads current parking coordinates and opens the existing detail screen when the user selects a marker. |
| 18 | `e6ebc795` | All 16 saved file versions occur in the included history. Later commits updated the event and page models. |
| 19 | `de47776e` | The saved Pulley controller, gesture handler, and example belong to a retired dependency. The city and festival maps now use UIKit. |
| 20 | `010c1179` | The current settings controller already provides the grouped layout, native switches, and cell registrations, with a later fix for action closure lifetimes. |
| 21 | `e2844382` | The Events controller already uses a collection view and diffable data source. Natural-language catalog keys replaced the two old translation keys. |
| 22 | `bf8b7ba3` | The intent extension already supplies both the short version and build number. |
| 23 | `e3e2aeb3` | The intent extension declares the supported intent. The main app has already removed the old declaration. |
| 24 | `e50cc5ae` | The saved map bounce change occurs in the included history. The other changes are formatting, old package pins, and user scheme state. |
| 25 | `a45551f7` | The current News widgets include the saved widget behavior. Carthage and the old Firebase callback have been retired. Archived signing material was excluded from inspection. |
| 26 | `83798e81` | All 15 saved Swift and package-lock versions occur in the included history. The current project has newer dependencies and a newer deployment target. |
| 27 | `f80c3ae0` | The old tab controller contains a commented networking experiment. The snapshot has no executable behavior to recover. |
| 28 | `08afc9c3` | The AR experiment depends on an archived prototype. The current app has no AR landmark route or controller. The snapshot retains the prototype. |
| 29 | `ecc9da2d` | The saved dashboard change occurs in the included history. Later project and scheme changes replaced the 2020 SDK settings and former GPX path. |
