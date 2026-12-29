# Mein Moers iOS release review, 29 December 2026

**Hold submission.** The fixes for saved streets and reminders merged in [iOS app #108](https://github.com/LambdaDigamma/moers-ios/pull/108) and [Android app #109](https://github.com/LambdaDigamma/moers-ios/pull/109). Verify an upgrade from the store version, hide outdated parking counts and correct the city release workflow. Horizon processes new jobs. The ENNI schedule runs weekly. The [iOS and Android checks](2026-12-29-city-app-contracts.md) cover both clients and a first OpenAPI integration.

The first app tests used [0e818057](https://github.com/LambdaDigamma/moers-ios/commit/0e818057533500f1f691b7a68061ae02ef98f13a). The [client test record](2026-12-29-city-app-contracts.md#test-scope) separates these results from the later tests on [07cd70ad](https://github.com/LambdaDigamma/moers-ios/commit/07cd70ad86687e74f45cb26e43f39fd181e2883b) and [1bd0f013](https://github.com/LambdaDigamma/moers-ios/commit/1bd0f0139751799eaa946203ca33b39f3efb3105). The backend moved from 6ec9d3db to [c036c6e3](https://github.com/LambdaDigamma/moers-web/commit/c036c6e3057459429ba26f7699bf0615d326b04d) on 29 December. The [production deployment](https://github.com/LambdaDigamma/moers-web/actions/runs/52496161073) succeeded at 10:07 UTC. The worker fix deployed at 10:38 UTC. The [responsive image deployment](https://github.com/LambdaDigamma/moers-web/actions/runs/52511209967) put [ae482dfd](https://github.com/LambdaDigamma/moers-web/commit/ae482dfd254bc47be07f9e9e0bcd5688ac6d53f9) into production at 11:37 UTC. The [worker deployment](https://github.com/LambdaDigamma/moers-web/actions/runs/52528391623) put [2a6b0b4e](https://github.com/LambdaDigamma/moers-web/commit/2a6b0b4e10c5e15cd8df97d190363490b4ac8b21) into production at 13:22 UTC. All five services passed health checks. The [ENNI deployment](https://github.com/LambdaDigamma/moers-web/actions/runs/52559458974/attempts/2) put [8fc7f286](https://github.com/LambdaDigamma/moers-web/commit/8fc7f286a2b1ad1fc6c64c79a88f15b8ee467acd) into production at 16:15 UTC. The [ENNI scheduler deployment](https://github.com/LambdaDigamma/moers-web/actions/runs/52567229928/attempts/2) put [40a1ca60](https://github.com/LambdaDigamma/moers-web/commit/40a1ca60d8789de440432af52ed9f9cc3320093d) into production at 17:01 UTC. All five running images and health checks matched. Both OpenAPI files stayed unchanged.

## Release gates

1. **Fix the upload lane before use.** In `ios/fastlane/Fastfile`, remove output of the token and encoded credentials. Check prior log access and rotate the credential if exposed. This review did not establish past exposure. The city workflow selects Xcode 26.3 for a project that has only `project.xcproj`. Use a runner with Xcode 27 as in the Festival workflow. Verify the bundled versions of the app, widgets and intent extension after an authorized archive. The lane edits plists while the project also declares version settings.
2. **Prepare a new store version.** The [German listing](https://apps.apple.com/de/app/mein-moers/id1305862555) and the local app both use 3.3.3. Local build is 66. The workflow defaults to a build-only increment. Choose a higher marketing version and check the next build against App Store Connect. The upload lane skips metadata, screenshots and store version creation or update. Review German and English notes, screenshots, support and privacy links, privacy declarations and review information separately.
3. **Check saved streets on upgrade.** [Backend #107](https://github.com/LambdaDigamma/moers-web/pull/107) is live. The [current list](https://moers.app/api/v2/rubbish/streets) has 985 streets. The [all-years list](https://moers.app/api/v2/rubbish/streets?all=1) has 986. All 184,906 pickups matched the ENNI export. An isolated read-only check on the live database matched all street fields on both sides of Berlin midnight. ID 763 has no January pickups. In 2027 number 104 belongs to 762. The next even range starts at 106 for ID 1054. Ask the resident to confirm an ambiguous selection. See the [production import and update checks](2026-12-29-city-app-contracts.md#production-import-and-future-updates). The production scheduler runs on Mondays at 03:30 Berlin time.
4. **Do not present old occupancy as current.** [Parking areas](https://moers.app/api/v1/parking-areas) and [dashboard](https://moers.app/api/v1/parking/dashboard) reported the last update at 05:10 UTC on 23 October. The server marks data outdated after six hours. DefaultParkingService discards the sibling source object. The dashboard uses a 24-hour check on the newest timestamp and defaults to now if all dates are missing. ParkingArea treats missing occupancy as zero. Keep locations available, suppress unreliable counts and display the translated notice across dashboard, list, map and detail. Test pending, outdated, missing readings and cached data that expires offline. All 14 records from the [city parking source](https://www.moers.de/jsonapi/media/remote_parking_lot) were out of date. At 10:10 UTC all 3,360 readings recorded in the previous 23 hours had old source timestamps. PR #100 corrected history caching and number types. The importer still records old readings with a new creation time.
5. **Verify the updated collection flow in the release build.** The merged fixes guard the iOS picker, retain saved times and compute reminders on the previous Berlin day. The old calculation gave 2,984 incorrect dates across 974 streets. Both clients now agree on all 84,464 day groups for 2027. The simulator and emulator each delivered a local reminder. Test permission changes, widget refresh and an unattended background run on an upgraded phone. Check that the [opening alert](2026-12-29-city-app-contracts.md#native-background-refresh-and-fallback) stays in place if iOS does not start the task. See the [native iOS scheduling decision](2026-12-29-city-app-contracts.md#notificationqueue-evaluation) and the [Android recovery tests](2026-12-29-city-app-contracts.md#android-changes).
6. **Verify the release candidate.** Test fresh installation and upgrade from 3.3.3, saved streets, event favorites, filters and detail links, news, radio, parking, notifications and widgets. Check German and English, offline launch, small and large screens and update dismissal. Verify the production configuration and the signed candidate separately. No release or App Store Connect operation was run.

### Privacy and store links

Both local support URLs and the English privacy URL point to the legacy host, which returned HTTP 404. The [German privacy URL](https://moers.app/legal/privacy) returned 200. Verify the actual listing separately because the upload lane skips metadata. The simulator app contains SDK privacy manifests. I found no app-owned manifest in the city sources or at the root of the built app. The app directly uses UserDefaults and enables Firebase Analytics in setupThirdParties. Check the app and each extension against [Apple’s privacy manifest guidance](https://developer.apple.com/documentation/bundleresources/adding-a-privacy-manifest-to-your-app-or-third-party-sdk), declare applicable reasons, remove registration token logging, and compare the archive privacy report with the store answers.

## Production findings after deployment

The [five fixes from #70](2026-12-29-backend-pr-70.md) are live. All 14 functional checks passed. The news import ran once at 10:15 UTC. The parking and radio jobs completed at 10:10 and 10:15 UTC. All three broadcast identifiers matched the source calendar. The following problems also existed before deployment.

### Horizon recovery and event coverage

[PR #104](https://github.com/LambdaDigamma/moers-web/pull/104) restored workers in [production run 52501457349](https://github.com/LambdaDigamma/moers-web/actions/runs/52501457349) at 10:38 UTC. Laravel 12.69.1 read `--stop-when-empty-for` before it could reserve a job. Horizon 5.45.0 did not define that option. The supervisor still reported that it was running. The update requires [Horizon 5.47 or later](https://github.com/laravel/horizon/releases/tag/v5.47.0) and locks 5.52.0. A regression test runs one pending job and checks both its result and the empty queue.

I checked all 132,232 ready jobs. None had started. There were no delayed or reserved jobs. The oldest entry was from 6 September and the newest was from 29 December. The job list and its notification list have private backups on the production host. Both lists remain under separate Redis keys outside the active queue. Both sets of SHA-256 checksums match. No archived job was replayed or deleted. Keep the lists separate from the live queue.

| Archived work | Recovery decision |
| --- | --- |
| 102,128 city event jobs | Exclude 73,208 for expired or unpublished events and 28,806 duplicates. Compare the remaining 114 source IDs with the current city records. Leave 20 unchanged. Import 91 missing events and 3 revisions with fresh source URLs, at most three at a time. |
| 15,095 responsive image jobs and 15,009 conversion jobs | Of 15,095 media IDs, 14,235 no longer existed and 74 belonged to past events. The event import replaced two of the remaining headers. Check the original file and the stored variants for the remaining 10 event and 774 news headers. Generate only missing files for active records. |

The [city event feed](https://www.moers.de/jsonapi/node/event?filter%5Bstatus%5D=1) had 115 published records, including one past event. All 114 current or upcoming events matched the database by source ID. The [event list](https://moers.app/api/v1/events?page%5Bsize%5D=50) returned all 112 events that start today or later. Two ongoing events started earlier. Both clients keep their saved IDs but omit them from visible favorites after a list refresh. See the [client tests](2026-12-29-city-app-contracts.md#events-and-favorites). The detail responses for [event 1](https://moers.app/api/v1/events/1) and [event 2](https://moers.app/api/v1/events/2) matched the source. All 26 January events were present, up from 2. Titles, links and dates agreed. The four event pages and five detail responses passed the deployed OpenAPI response checks. Both the pinned German and unpinned English requests returned the expected version and language.

All 82 public URLs for the images in the city feed returned HTTP 200. The 32 remaining records had no source image.

The 774 news headers and 10 older event headers passed storage checks. The two event headers that the import replaced also passed. The 11:15 news import replaced two more headers. I checked the replacements separately. By 11:29 UTC all 786 selected owners had one header with the required conversions, phone dimensions and responsive sizes. The live queue was empty.

Two jobs failed during the initial recovery. I restored both outputs and kept the failed jobs in the history.

- The storage service returned HTTP 403 to a check for a missing phone file. Before generating it, I verified the active record, read the original and checked the file listing twice. A 403 alone does not establish that a file is absent. Some older media checks still returned 403 during the recovery. `Media::existsOnDisk` can omit an image when this happens.
- A 7,952 × 5,304 photo for [event 811](https://moers.app/api/v1/events/811) exhausted the worker's 256 MiB PHP limit. One isolated process generated its missing sizes with a 512 MiB limit. It used 360 MiB and preserved the original checksum. [PR #105](https://github.com/LambdaDigamma/moers-web/pull/105) limits the long edge of responsive copies to 2,048 pixels for GD images over 20 megapixels. The original, phone, thumbnail and Open Graph settings stay unchanged. A local Redis worker imported the city's actual image twice with a peak of 239.5 MiB. The 42 megapixel portrait stress test came close to the limit at 254.5 MiB. GD must still decode the original.

After deployment the new worker generated one more missing phone copy for [event 1039](https://moers.app/api/v1/events/1039). Its original checksum and 18 existing responsive sizes stayed unchanged. All 82 current event images then had phone and responsive files.

### Scheduled import at 12:00 UTC

The scheduler started the command at 12:00:01. By 12:01:17 Horizon had completed one import for each of the 115 published city IDs. The source includes one past event. All 115 database rows had a new publication time. No source ID was missing or duplicated. All 83 phone jobs and 82 of 83 responsive image jobs finished automatically.

A reused worker exhausted its 256 MiB limit while optimizing the new responsive copies for event 811. A fresh process with the same limit generated only the nine missing files. It used 198 MiB. The original SHA-256 checksum matched. The largest copy measured 2,048 × 1,366 pixels. The phone copy measured 1,200 × 800. The failed job remains in history, bringing the total to three. A storage audit found all 82 active city originals, 246 named variants and 807 responsive files.

One API read omitted the header link for [event 1108](https://moers.app/api/v1/events/1108) when storage returned HTTP 403. The next read included it. Of 61 affected paths logged from 12:00 to 12:15 UTC, 60 still had media records. All 60 originals were listed. I read the originals for the eight active owners, including event 1108. The other 52 belonged to past or inactive events. At 12:17 UTC both German and English detail requests for events 1108 and 811 returned working image links. Investigate intermittent storage checks separately. Do not generate replacements solely because a request returned 403.

### Worker replacement deployed at 13:22 UTC

The same photo failed in the optimizer when a worker already held 80 MiB. A 42 megapixel portrait could fail with 53 MiB in use. A memory threshold of 64 or 56 MiB did not cover both cases. [PR #106](https://github.com/LambdaDigamma/moers-web/pull/106) sets `maxJobs = 1` for the default production supervisor. This makes Horizon start a fresh process for the next job. It keeps the PHP memory limit at 256 MiB and retains the existing concurrency, queues and retry policy.

The two-job regression failed on the previous settings and passed with the change. All 77 focused tests passed with 779 assertions, including both OpenAPI generation checks. A local Horizon supervisor imported the real city record three times. All nine jobs finished on separate workers. The image checksum and event ID stayed constant. A mixed set of 40 image jobs took 18 seconds with one job per worker and 10 seconds at the 64 MiB threshold. A separate local run processed 115 imports with simulated city responses and 166 actual image jobs in 33 seconds. This test used local storage. All 281 jobs completed on distinct workers. The peak was 252.5 MiB. GD must still decode each original. These timings do not predict production throughput.

After deployment, the running worker used `--max-jobs=1`, one attempt and a 60-second timeout. The supervisor still allows up to ten workers. The PHP limit was 256 MiB. The live queue was empty. Both the German and English API and image checks for events 811 and 1108 passed.

At 14:34 UTC all 114 current events matched the city feed. One complete API read returned 58 of 82 expected header links. The application recorded 24 HTTP 403 responses while checking 24 distinct originals for current city events. A second read returned all 82 links. Each affected original then passed the storage check and a public HTTP 200 check with the expected byte count. Storage still held all 246 named variants and 807 responsive files. Treat this as a separate availability issue. Check missing files and unavailable storage separately. Keep the existing behavior for confirmed deletions. The nullable `headerImageUrl` field can pass schema validation in either case.

### Unattended import after #106

On 29 December the production scheduler ran at 16:00:01 UTC. Horizon received 115 event jobs. All 115 distinct city IDs matched the receipts and refreshed database rows. There were no missing or duplicate jobs. The last event job finished at 16:02:13. Each of the 83 new headers had a completed conversion job and a completed responsive image job. By 16:03:48 all 281 jobs had succeeded, with no memory errors or new failed records. The longest responsive job took 51.39 seconds against a 60-second timeout. The queue had zero ready, reserved or delayed jobs. Checksums for both archived Redis lists matched their sealed backups. Each list still held 132,232 entries with no expiry.

The worker regenerated event 811 without intervention. The original 7,952 × 5,304 JPEG retained its SHA-256 digest. The phone copy was 1,200 × 800. The nine responsive copies ranged from 2,048 × 1,366 to 547 × 365. All three named files were present. The 786 owners from the recovery plan still had complete conversion and responsive metadata, including 16 updated headers.

The production API pages returned 112 unique events in date order. The two ongoing details brought the count to 114. Titles, start and end times and revision checks agreed with the city. All 26 January events were present. The API had exactly 82 image links for the 82 active events with source images. All 82 returned HTTP 200 and image content. The other 32 had no source image. Storage held 246 named variants and 807 responsive files. Two S3 access errors occurred while the import ran. After the rollout of #107 the API still matched all 114 events and all 82 public links returned images. Four later S3 checks returned 403 for event originals outside the current city set. All four files were listed with the expected sizes. Monitor this intermittent problem separately.

Keep the private archive isolated. Monitor the age of the oldest queued job, successful completions, failures by class and source coverage. The supervisor health check alone missed the outage.

~~~mermaid
flowchart TD
    A["132,232 ready jobs"] --> B["Back up both lists and verify checksums"]
    B --> C["Isolate both Redis keys"]
    C --> D["Deploy #104 and test a worker"]
    D --> E["Compare 114 city IDs with stored revisions"]
    E --> F["Import 91 missing and 3 changed events"]
    F --> G["Restore missing images on active records"]
    G --> H["Deploy #105 before the scheduled import"]
    H --> I["Verify 115 imports and 165 of 166 automatic image jobs"]
    I --> J["Restore nine sizes for event 811 in a fresh worker"]
    J --> K["Verify storage, API responses and original checksum"]
    K --> L["Deploy #106 with a fresh process for each job"]
    L --> M["16:00 UTC completes 115 event and 166 image jobs"]
    M --> N["Verify 114 active events and 82 public header images"]
~~~

### Verify news and hourly commands

- All 20 current Rheinische Post items were stored. The [first page](https://moers.app/api/v1/feeds/1/posts) started on 8 March. Before the 14:15 UTC update the last page, 184, ended on 29 December. The [embedded feed](https://moers.app/api/v1/feeds/1) also returned the oldest items. The PostgreSQL sort is ascending despite the documented newest-first order. Test both endpoints with more than one page before changing ordering. Both city clients currently read RSS directly.
- The 14:15 UTC news run finished once. All four conversion jobs and all four responsive image jobs finished by 14:15:09. Storage contained four originals, 12 named variants and 26 responsive files. One article was hidden by its publication time. All 20 [Rheinische Post feed](https://rp-online.de/nrw/staedte/moers/feed.rss) dates had offset +01:00. The database stored the wall time as UTC for all 20. The 14:57 +01:00 article was already public at 13:57 UTC, but the backend stored 14:57 UTC. At 14:18 and 14:34 UTC the row was linked to feed 1 and absent from the published query and last API pages. At 14:57:32 UTC it appeared in the published query and on page 185 without another import. The feed count went from 1,841 to 1,842. Convert the parsed date to UTC before storage. Test winter, summer and UTC offsets. Check existing dates separately. The importer predates #102.
- At 15:01 UTC feed 1 had 1,842 unique published posts. For 1,094 of them the German title and external link were absent while the English keys had values. The first ten posts had matching IDs in both languages. In German all ten titles, summaries and links were empty. In English all ten were populated. The two rows on page 185 had values in both languages. Check the original content and agree on a fallback before migrating or relabeling historical posts. The 15:15 UTC external import completed once in two seconds. No image work was queued for that run.
- Lokalkompass returned HTTP 200 with zero items. NRZ returned 404. The command catches errors for each feed, so it can return success when a source fails. Feed 3 has the name NRZ but belongs to `moers-festival-news`. No NRZ articles were found in its published posts. Resolve ownership before restoring the NRZ source. Matching by name alone could put city articles in the Festival feed.
- The separate hourly Adolfinum and Mediathek commands failed at 10:00 UTC on the old release. The new schedule still contains both names, but Artisan does not register either command. At 16:00 the scheduler marked both commands DONE. Artisan still did not list them. The application log recorded both command errors. Check command registration and the resulting records before deciding which integrations to restore.

## Backend pipeline

| Work | Decision |
| --- | --- |
| [#70](https://github.com/LambdaDigamma/moers-web/pull/70), architecture | PRs #99–103 are deployed. The old branch has 32 unique commits, lacks 186 master commits and has 45 conflicting paths. Use it as a reference. See the [commit-by-commit review](2026-12-29-backend-pr-70.md). |
| [#107](https://github.com/LambdaDigamma/moers-web/pull/107), ENNI import | Deployed and verified on 8fc7f286. Correct the startup order before a future migration. The first deployment reported success while three services had rolled back during sitemap generation. |
| [Backend #108](https://github.com/LambdaDigamma/moers-web/pull/108), weekly updates | Deployed and verified on 40a1ca60. A preview and a targeted scheduler run matched all 184,906 pickups. The first unattended Monday run is due on 4 January at 03:30 Berlin time. |
| [#68](https://github.com/LambdaDigamma/moers-web/pull/68), update endpoint | Conflicts. The operation is for Festival and is already documented on master. The live v1 endpoint returned false for both force_update and enable_closing. Compare configuration overrides before closing it. City uses AppStoreUpdateStatusFetcher. |
| [#92 through #98](https://github.com/LambdaDigamma/moers-web/pulls?q=is%3Apr+is%3Aopen+author%3Aapp%2Fdependabot) | Seven mergeable Composer updates. Check date handling, spreadsheet imports, routing and HTTP behavior, plus rich text rendering for the Tiptap major upgrade and CommonMark. Investigate failed Dependabot jobs separately from successful deployments. |
| CMS and other branches | Page editor PRs #86–89 and media backfill #91 are merged. The PHP pin landed in #69. The old API documentation branch predates the current contract. Review the current API tests before reusing its changes. |

## API design and migration

The backend uses PHP OpenAPI attributes, L5 Swagger and shared processors. The general OpenAPI 3.1 document has 33 paths including legacy Festival operations. Festival v2 has a separate document. The server has one dated baseline, 2026-12-01. It uses the oldest version for unpinned clients. A production event request with the baseline returned the same version and varied by language and version. City uses handwritten Swift and Kotlin services. The Festival apps use generated Swift and Kotlin clients and set the version header. Their committed document has the same version string as production but still contains one removed path. See the [document comparison and parking selection](2026-12-29-city-app-contracts.md#first-openapi-integration).

~~~mermaid
flowchart TD
    A[Laravel routes and PHP attributes] --> B[Generate OpenAPI documents]
    B --> C[Compare committed YAML and validate HTTP fixtures]
    C --> D[Check breaking changes and version downgrades]
    D --> E[Pin backend commit and select city operations]
    E --> F[Generate Swift client and version constant]
    E --> K[Generate Kotlin client and version constant]
    F --> G[Service adapters preserve app models and caches]
    K --> G
    G --> H[City apps and extensions]
    H --> I[Send Moers-Version and Accept-Language]
    I --> J[Laravel renders the requested version]
~~~

The diagram shows the proposed city workflow. The following steps close the current gaps.

- **Correct the contract gaps first.** Production returns empty arrays for some object fields. This affects `media_collections` on [locations](https://moers.app/api/v1/locations), organisation events and feed posts. Feed media can also return an empty array for `custom_properties`. Organisation events mask the ID of an unlisted owner with null, while the schema requires an integer. Preserve that privacy rule. Add tests on the raw JSON for populated objects, empty objects, empty arrays and null. Check shipped clients before changing a representation.
- **Enforce the existing contract.** Run OpenApiSpecTest and OpenApiContractTest plus affected module tests in pull requests. The existing breaking-change workflow watches only openapi-festival.yml. Cover openapi.yml too. Regenerate from PHP even when a contributor forgets to change YAML. Require a VersionChange and tests of old and new representations for breaking changes. Test missing and unsupported headers, translated responses and cache variation.
- **Reuse the Festival approach.** Pin the backend revision, filter by operation ID and generate from the existing general document. Use /api as the base with the documented v1 and v2 paths. Keep generated types internal. Map status codes, dates, pagination and nullable fields in service adapters. Preserve domain models, database records and widget storage. Test unknown source statuses as unavailable. Keep third-party services separate.
- **Test generated fields before integration.** [Swift and Kotlin probes](2026-12-29-city-app-contracts.md#generator-tests-on-the-current-document) verified seven operations. Swift omitted contact and notice. Kotlin could not decode unformatted numbers with the default settings. Two changes to the local generator inputs fixed the probes. The public contract stayed unchanged.
- **Migrate in small steps.** Start with parking because it needs the source metadata. Follow with waste after rollover checks, then events, feeds and radio. Compare adapter results with recorded responses before switching each service. Keep app CI responsible for deterministic regeneration and compilation. Do not require a live backend for routine app tests.

Before the queue recovery, I checked 11 production responses against the deployed OpenAPI 3.1 response schemas using a JSON Schema 2020-12 validator. Eight passed after deployment, up from seven. Parking detail now returns numeric rates and hours. Three responses still had existing type mismatches. For the Mein Moers organisation endpoint, 228 organisation IDs were null and 83 media collections were arrays. All 34 locations returned arrays for media collections. Feed 1 had nine media entries with array-valued custom properties and one post with an array-valued media collection. This check covered the sampled JSON structure and types. It excluded format validation and endpoint semantics such as news ordering.

At 12:27 UTC I checked the three affected endpoints again. The [organisation events](https://moers.app/api/v1/organisations/mein-moers/events?page=1) response had 226 distinct events on page 1 and none on page 2. The database query also returned 226. The response masked the owner ID for all 226 events. There were 106 array-valued media collections. Of these, 83 events had no media rows. The other 23 were past events with original files that returned HTTP 403 during the read. All 23 files later passed both listing and existence checks. The location and feed type mismatches remained. The separate [city events API](https://moers.app/api/v1/events?page%5Bsize%5D=50) passed schema validation for all four pages and five details. Its 114 current events matched the city feed. All 82 image links returned HTTP 200.

### Checks across the city API

The 15:00 UTC check covered all 18 non-Festival GET operations in the general document. Each request used German and `Moers-Version: 2026-12-01`. Each returned HTTP 200, the expected language and version, and both `Vary` fields. I checked the raw JSON against the deployed schemas with JSON Schema 2020-12 and format checks. Twelve operations passed. The six remaining responses failed structural checks.

| Operations | Result on the tested responses |
| --- | --- |
| Event index and detail, radio index and detail, parking index, dashboard and detail, v1 and v2 waste lists and pickups, tracker | All 12 passed. Tracker returned an empty list, so no populated tracker record was tested. The German v1 and v2 waste responses matched after removing the v1 envelope. |
| Locations index and detail | All 34 list rows and the selected detail used an array for an empty `media_collections` object. |
| Feed, feed posts and post detail | Empty arrays occurred in object fields, including `custom_properties`. All ten German post links on the first page were empty strings, which fail URI validation. |
| Organisation events | 226 owner IDs were null, 83 media collections were arrays and two `full_url` values failed URI checks. Preserve the owner privacy rule. |

All 14 unpinned app samples passed schema and format checks. The request with an unsupported version on the parking dashboard returned the documented 400 body. A separate missing-record check used ID 0 on event, parking, radio and both waste pickup routes. All five returned valid 404 bodies. Only events returned the version and language headers. With an unsupported version, those four model-bound lookups still returned 404. The event lookup and an existing parking ID returned 400. In `bootstrap/app.php`, route model binding runs before version handling. Cover both missing and existing records in API middleware tests. Preserve the documented error body and check header and cache behavior separately.

### Repeat check after deployment

The 20:06 UTC check used the same 18 operations, German and version `2026-12-01`. All returned HTTP 200. Each response listed both `Accept-Language` and `Moers-Version` in `Vary`. The same 12 operations passed and the same six failed. Object and URL error counts can vary between requests. The two waste APIs returned the same 985 current streets, 986 streets across years and 95 pickups for street 225. The tracker still returned an empty list.

## Simulator results

Xcode 27.3 RC built Debug (Production) on the iOS 27.3 simulator. The English FullTestPlan configuration reported 26 waste, 19 parking and 135 event tests. Of these, 170 passed and 10 event tests skipped because of locale. No test failed. Widget timeline reloads logged connection errors in the test process. Verify actual widget updates on a device. The [additional client tests](2026-12-29-city-app-contracts.md#test-scope) cover 100 German simulator tests, the Android debug build and 34 module tests. The iOS runs overlap.

## Physical device check

The signed Debug (Production) build 3.3.3 (66) from [07cd70ad](https://github.com/LambdaDigamma/moers-ios/commit/07cd70ad86687e74f45cb26e43f39fd181e2883b) installed and launched on an iPhone Duo. The running process used the newly installed app. This confirms startup only. An upgrade from the store build, an unattended background refresh, reminder delivery and widget updates on a physical device still require tests.
