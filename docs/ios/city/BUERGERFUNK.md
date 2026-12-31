# Bürgerfunk on iOS

Open **Other → Community radio** or use the existing Bürgerfunk route. Opening the list or a detail sheet does not start audio. Tap the station to hear Radio K.W. Tap the play button on a recording to hear it, or tap the row for its description and controls.

## Public sources

Checked on 31 December 2026.

| Source | Use in Mein Moers |
| --- | --- |
| [City schedule API](https://moers.app/api/v1/radio-broadcasts) | JSON with programme titles, times, descriptions, photos and producer links. The backend also has a route for an individual broadcast. |
| [NRWision podcast feed for Radio K.W.](https://www.nrwision.de/mediathek/radiosender/radio-kw/rss/100/feed.rss) | RSS metadata and audio enclosure URLs. All 100 items in the checked response had an audio enclosure. Only 62 items in the [Moers city feed](https://www.nrwision.de/mediathek/orte/moers/rss/100/feed.rss) had one. |
| [Radio K.W. stream addresses](https://www.radiokw.de/on-air/webradio/webradoiadressen) | The player opens the [station's public live URL](https://stream.lokalradio.nrw/444zcmj). The station can change the final server behind the redirect. |

NRWision documents [RSS subscriptions](https://www.nrwision.de/mitmachen/wissen/podcast/abonnieren) and [web embeds](https://www.nrwision.de/mitmachen/wissen/embedding). No public REST or GraphQL catalogue API was found. The Mein Moers backend command `radio-broadcasts:load-mediathek` reads and counts the same RSS entries. It does not expose a catalogue endpoint. The app reads the feed directly with FeedKit. Search covers titles and descriptions in the feed. A link at the end of the list and in empty search results opens the [full station archive](https://www.nrwision.de/mediathek/radiosender/radio-kw/).

The [Moers location feed](https://www.nrwision.de/mediathek/orte/moers/rss/100/feed.rss) mixes TV and radio. In the check it contained 62 audio items. The station feed provided 100 audio items, dated 21 August 2025 to 25 November 2026. Each included an HTTPS enclosure, artwork, a duration and a summary. Publication can lag behind the broadcast. The schedule and the archive therefore have separate lists.

**Availability risk.** [NRWision announced the end of regular operations](https://www.nrwision.de/info/nrwision-stellt-betrieb-ein-stand-und-perspektiven) on 31 December 2026. Its plan for 2027 was to keep existing recordings accessible without adding new ones. Funding was still open at the time of the check. Verify the feed and enclosure URLs again before release.

## Playback and schedule

```mermaid
flowchart LR
    City[Mein Moers JSON] --> Schedule[Current and upcoming broadcasts]
    Feed[NRWision RSS] --> Archive[Searchable recordings]
    Schedule --> List[UIKit list and sheets]
    Archive --> List
    Schedule -->|User requests a reminder| Notification[Local notification]
    Notification -->|Tap reminder| List
    List -->|Play station| Live[Radio K.W. stream]
    List -->|Play recording| Audio[RSS audio enclosure]
    Live --> Player[One AVPlayer]
    Audio --> Player
    Player <--> Controls[Player sheet and tab bar]
    Player <--> System[Now Playing and remote commands]
```

[Bürgerfunk Moers](https://www.buergerfunk-moers.de/) normally starts at 20:04 Monday to Saturday and 19:04 on Sundays and public holidays, in Moers time. The station carries other programmes outside these hours. The app shows a programme as live only from its API start time up to its end time. This label follows the schedule, without identifying the on-air audio. Reminders use a one-time notification five minutes before the start. Tapping the reminder opens the radio list without starting playback.

The schedule and archive load independently. A failed request leaves the other source and the station available. Pull to refresh both, or retry a failed section. A failed refresh keeps previous entries on screen.

Live radio stops and reconnects at the live edge. Recordings support pause, seek and 15-second skips. The audio session starts on demand. The app uses the audio background mode and `MPNowPlayingSession`. The mini player shares the tab bar accessory with the optional update banner. The player takes priority over that banner and stays available while paused. Open it from any tab. A tap on the cover opens the full player. A long press shows the close action. Next follows the archive or search results in their original order, even after the list closes. At the end of that list and for the live station, the bar offers the AirPlay route picker. Recordings end without automatically starting another one.

On iOS 26 and later, UIKit places a `UITabAccessory` above the bottom tabs or beside the side tabs. With side tabs the map keeps its search field above the accessory. Closing the player restores the compact search card. Earlier versions place the same controls above the tab bar and add a bottom safe area inset. At accessibility text sizes the bar keeps the title on one line. VoiceOver reads the full title and source. On iOS 26 and later the archive search becomes a toolbar button at these sizes.

## Focused checks

Run the `Moers` workspace scheme and `FullTestPlan` on an available iPhone simulator with these filters.

```sh
-only-testing:CoreTests/BroadcastListViewModelTests \
-only-testing:CoreTests/RadioBroadcastViewModelTest \
-only-testing:CoreTests/RadioScheduleTests \
-only-testing:PlaybackKitTests \
-only-testing:MapFeatureTests/ResizabilityTests \
-only-testing:AppUpdateFeatureTests
```

For the map, use the `WidgetsExtension` scheme and its test plan. Run `Moers Unit Tests/MapSheetPresentationTests/testCompactSearchStaysAboveTheMiniPlayerAndReturnsAfterClosing` on an iPhone with side tabs. This test uses a label in the tab accessory and requires no audio.

The audio tests create local silence and require no station connection. On a configured device, check playback across app backgrounding, Lock Screen controls, AirPlay routing and audio interruptions. Check search, retry, the Map tab, dark appearance and accessibility text sizes. For scrolling performance, record a fast scroll through the archive with the Animation Hitches instrument.
