# Mein Moers store screenshots

Run the commands below from `marketing/`. The city workflow uses the German
light-mode UI and the neutral map design. It does not sign a release, change a
version, submit a build, or upload images.

```mermaid
flowchart TD
    Data["fixtures/city/de-DE.json and photos"] --> IOS["Simulator build and XCUITest"]
    Data --> Android["Debug activity on a disposable Pixel"]
    IOS --> Native["Check native captures by model and orientation"]
    Android --> Native
    Native --> Raw["public/mein-moers"]
    Raw --> Render["Remotion panorama for each display"]
    Bezel["Original Duo PNGs"] --> Import["Check size and SHA-256, then import locally"]
    Import --> Render
    Art["Moers map, pins, frames and headlines"] --> Render
    Render --> Check["Split and check 24 opaque RGB panels"]
    Check --> Apple["iOS Fastlane · 18 German files"]
    Check --> Play["Android Fastlane · 6 German files"]
    Apple --> Stage["Create a new upload folder and validate three ordered sets"]
```

## Reproduce the submitted files

Run `npm run archive:city` from `marketing/` to package the checked-in
Fastlane PNGs without starting an emulator, simulator or browser. The
archive `out/mein-moers-store.zip` preserves the 24 PNGs and their repository
paths. The matching JPG shows all displays. Use this command for an exact
copy. Rendering again can change anti-aliasing along a device frame.

## Generate all screenshots

Use a Mac with Xcode, the iOS simulator runtime for the models below, the
Android SDK, the project JDK and Gradle wrapper, Node, Bun, ImageMagick 7 and
`zip`. Install the marketing dependencies and resolve the app dependencies.
The verified simulator runtime was iOS 27.3. MapKit needs network access to
load the parking map. Use the Android SDK command-line tools, platform tools,
emulator and the Android 36 Google Play image for the host CPU. Set
`ANDROID_HOME` if the SDK is outside `~/Library/Android/sdk`.

For the first render, mount the iPhone Duo disk image from
[Apple Design Resources](https://developer.apple.com/design/resources/) at
`/Volumes/Bezel-iPhone-Duo`. Alternatively, set `MOERS_DUO_PNG_DIR` to the
folder with these two original PNG files.

- `iPhone Duo - Star White - Outer Closed Portrait.png`
- `iPhone Duo - Star White - Inner Open Landscape.png`

The export verifies each file's size and SHA-256 and copies it to the local,
ignored folder `public/frames/iPhone Duo/`. Later runs use these copies.
The frame covers the native capture at its transparent display opening.
Keep the full Apple frame upright, with the headline and pin outside the device.

```sh
npm run screenshots:city
STAGED="$(npm run --silent stage:city:ios)" || exit 1
```

The first command runs capture, render and Fastlane export in sequence.
It writes a preview of all displays to `out/mein-moers-fastlane.jpg` and
all 24 individual panels to `out/mein-moers-fastlane.zip`.
The second command requires the `asc` CLI. It validates six files per set
in store order. It returns a new `out/city-upload/run-…/de-DE` folder only
after all three sets pass. Other locales and retired sizes stay outside it.

The topic order is home, events, parking, rubbish, news and fuel. Each
display uses its own native capture. The three closed and three open Duo
views share one upload set. The test changes the hinge angle and checks
the active window width. XCUIScreen can encode the open screen rotated,
with EXIF orientation 6 and an even-sized 2006 × 2852 raster. The renderer
respects that orientation. The final landscape file is 2853 × 2007.

| Capture key | Model | Store pixels | Display type |
| --- | --- | --- | --- |
| `iphone-17-pro-max` | iPhone 17 Pro Max | 1320 × 2868 | APP_IPHONE_67 |
| `ipad-13` | iPad Pro 13-inch (M4) | 2064 × 2752 | APP_IPAD_PRO_3GEN_129 |
| `duo-outer` | iPhone Duo, closed | 1398 × 2034 | APP_IPHONE_DUO |
| `duo-inner` | iPhone Duo, open | 2853 × 2007 | APP_IPHONE_DUO |
| `android` | Pixel 10 Pro | 1080 × 1920 | phoneScreenshots |

Use the large iPhone and iPad sets for automatic scaling. Include the Duo
set to show the two native layouts. If App Store Connect requires a separate
medium iPhone set, add `--include-medium` to the capture, export, staging
and archive commands after `--`. This adds six native iPhone 17 Pro images
at 1206 × 2622 for `APP_IPHONE_61`. Check the
[screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
and the selected version before adding a display.

## Update the examples or a device

Edit the shared sample data in `fixtures/city/de-DE.json`. Use the photo
file name without its extension for `photo`. The editorial photos are
generated examples. Keep the locality set to Moers. Do not enter a home
address. The event calendar uses 24 September 2027, Europe/Berlin. Relative
news and parking times use the fixture offsets. The actual map tiles and
OS rendering can change between captures. Keep the approved native PNGs
under version control to reproduce the artwork independently of the apps.

```sh
npm run capture:city:ios -- iphone-17-pro-max
npm run capture:city:ios -- --skip-build ipad-13 duo-outer
npm run capture:city:android -- --preview
npm run export:city:fastlane
```

Use `--skip-build` only with a current test build or debug APK. Rebuild the
Android app after fixture changes because the debug build packages the
data. Both capture scripts accept `--preview` to leave the tracked PNGs
unchanged. Inspect the new files in `out/city-native/<key>/`.

The iOS script creates or reuses only simulators named `Mein Moers Store - …`.
It sets light mode, standard text size and the clock. On iPads it sets
German system preferences and hides the host date in the status bar. The
test requires the screenshot launch argument and fixture directory. The
Android script starts a read-only instance of `Marketing_Pixel_10_Pro` and
checks the 1280 × 2856 screen and expected UI before copying. The activity
and its assets are only available in debug builds.

## Inspect and deliver

```sh
npm run export:city:fastlane -- --ios-only --out out/review
npm run lint
./node_modules/.bin/bun test src/scripts/city-fastlane.test.ts src/scripts/festival-fastlane.test.ts
```

An explicit `--out` keeps Fastlane unchanged. Use
`npm run export:city:fastlane -- --ios-only` to write the Apple files
without changing Android. Inspect the panoramas,
especially the locality and parking symbol on the dashboard, the native
map credits, the iPad dashboard cards and the two Duo layouts. The
standard export writes to the following repository directories.

- `ios/fastlane/snapshots/de-DE/`
- `android/city/fastlane/metadata/android/de-DE/images/phoneScreenshots/`

Upload only after approval. Check the editable version and selected build.
For Apple, use the staged directories and target one display type at a time.
Set `ASC_PROFILE` and `VERSION_ID` for the intended version before this dry run.

```sh
STAGED="$(npm run --silent stage:city:ios)" || exit 1
test -n "$STAGED" && test -d "$STAGED" || exit 1
for directory in "$STAGED"/APP_*; do
  asc --profile "$ASC_PROFILE" screenshots upload --app 1305862555 \
    --version-id "$VERSION_ID" --locale de-DE --device-type "${directory##*/}" \
    --path "$directory" --replace --dry-run || break
done
```

Check every replacement before changing `--dry-run` to `--confirm`.
Replacement affects only the specified display and locale. Check the
remote list separately for obsolete German sets. Back up the files and
confirm the localization, set IDs and checksums before an approved removal.
Verify the remote order, processing state and source checksums before submission.
For Google Play, replace only the German phone screenshots for
`com.lambdadigamma.moers`. Verify the SHA-256 values in upload order. Do not
use a binary release lane for screenshot changes.

## Design previews

`npm run export:city:series` exports the iPhone and Android panoramas,
a JPG and a ZIP with 12 PNGs in `out/`. Use
`npm run export:city:series -- --palette stadtfarben --out out/farbvarianten/stadtfarben`
for a palette preview. The other options are `neutral`, `kobalt` and
`koralle`. In Remotion Studio, select `mein-moers-serie-<key>`.
Use `npm run export:city` for the five earlier home screen designs.

The dotted route is decorative. The geometry in `moers.svg` comes from
the ATKIS Basis-DLM of
[Geobasis NRW](https://www.bezreg-koeln.nrw.de/system/files/media/document/file/lizenzbedingungen_geobasis_nrw.pdf).
