# Festival store screenshots

Both platforms read the same recorded festival API responses from
`marketing/fixtures/festival/{de-DE,en-US}/`. Capture does not refresh them.
The first recording contains 121 events and 23 venues from May 2026.
It uses event 774 on day two and venue 18 (Bühne Kastellplatz).
The logo already advertises 2027. Check the programme year and photo rights
before publication.

```mermaid
flowchart TD
    API[Festival API v2 and media] -->|Manual refresh| Files[Local responses, selection, photo and GeoJSON]
    Files -->|Debug emulator| Compose[Android production mappers and Compose screens]
    Files -->|Debug simulator| Transport[iOS local API transport and map layers]
    Transport --> Snapshots[AutomaticSnapshots]
    Compose --> PNG[Android PNGs]
    PNG --> Remotion[Remotion with Inventas Pixel frame]
```

## Change the programme year

Run this only after the new programme is available. Use Python 3.9 or later
and curl. Select a venue with a full schedule. For example, if the 2027 API
still uses venue 18, run these commands from the repository root.

```sh
python3 marketing/fixtures/refresh_festival.py --year 2027 --venue 18
python3 -B -m unittest discover -s marketing/fixtures
```

The recorder reads the API version from `api/openapi-festival.yml`. It selects
the first scheduled event on day two, with a 03:00 Europe/Berlin day boundary.
It requires a JPEG for this event. It checks the year and both languages before
replacing the locale directories. Review the diff, then repeat both captures.
The recorder saves the selected photo and festival overlays. It does not archive
all linked media or base map tiles from Apple and Google.

## Capture on iOS

Run the existing `AutomaticSnapshots` UI test in a Debug simulator from the
checkout that built the tests. The test selects the locale directory, day and
event from the local files. The app uses a separate database for this run.
Ordinary launches continue to use the configured server.

## Capture on Android

From the repository root, run `./android/festival/screenshots.sh`. This replaces
the eight source PNGs. The script starts a read-only instance of the
`Marketing_Pixel_10_Pro` Android virtual device on port 5584. Set `MARKETING_AVD`
to use another 1280 × 2856 Pixel emulator with API 33 or later. Set
`MARKETING_PORT` to use another free emulator port. The script installs the
debug APK, copies the programme, venues, selection, photo and eight GeoJSON
layers, then captures the timetable, event, map and information screens in both
languages. It stops the emulator on exit.

Run `./android/festival/screenshots.sh --map-only` to replace only the two maps.
The native map uses local festival data. Google Maps supplies the base map, so
the emulator needs a network connection and a working Maps configuration.
The script waits for the map to load before capture.

## Check the map in the normal Android app

Open Map in the main activity, select a venue, expand the panel, then collapse
and dismiss it. The Google logo must stay above the panel in each position.
When the panel leaves less than 240 dp for the map, the map controls hide.
They must return when the panel closes. The screenshot uses this same layout.

## Render the Android store images

From the repository root, run these commands with Node.js, Bun and ImageMagick 7
installed. Skip `npm ci` if the locked dependencies are already installed.

```sh
cd marketing
npm ci
npm run export:android
```

Remotion reads the native 1280 × 2856 PNGs in
`marketing/public/festival-android/{de-DE,en-US}/`. The Inventas Pixel 11 Pro
frame has the same display dimensions as the Pixel 10 Pro emulator.
To preview the layout, run `npm run dev` and select `moers-festival-android`.

The export writes four 1080 × 1920 PNGs per language to
`marketing/out/screenshots/<locale>/moers-festival-android/`.
It also copies the four images in order to
`android/festival/fastlane/metadata/android/<locale>/images/phoneScreenshots/`
using names such as `1_de-DE.png`. German goes to `de-DE`. Both `en-US` and
`en-GB` use the English render. The export does not upload images to Google Play.

For a preview without Fastlane changes, specify an output directory from
`marketing/`, for example
`bun run src/scripts/export-stills.ts --android --locale de-DE --out ./out/preview`.
