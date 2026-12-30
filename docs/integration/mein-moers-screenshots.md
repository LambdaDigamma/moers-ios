# Mein Moers store screenshots

Run these commands in `marketing`. Use the project dependencies, Bun,
ImageMagick 7 and `zip`.

```sh
npm run export:city:series
npm run export:city:series -- --palette stadtfarben --out out/farbvarianten/stadtfarben
```

The default palette is `neutral`. The other options are `stadtfarben`,
`kobalt` and `koralle`. In Remotion Studio, select `mein-moers-serie-iphone`
or `mein-moers-serie-android` and change the `palette` input. Use
`npm run export:city` for the five earlier home screen designs.

```mermaid
flowchart LR
    A[German app captures] --> C[Remotion panorama per platform]
    B[Moers map, pins, palette and copy] --> C
    C --> D[Six adjacent RGB images]
    D --> E[ZIP with 12 PNG files]
    C --> F[JPG with both panoramas]
```

The default export writes the JPG and ZIP to `out/`. The panoramas and the
two sets of PNG files go to `out/screenshots/de-DE/`. With `--out`, the JPG
and ZIP go to the specified directory and the PNG files go to its `de-DE/`
subdirectory. The city export does not upload files or update Fastlane.

## Replace the captures

The renderer reads existing PNG files from `marketing/public/mein-moers/`.
It does not start either app. Replace `iphone.png` and `android.png` for the
home screens. Replace `events.png`, `parking.png`, `rubbish.png`, `news.png`
and `fuel.png` in the matching platform directory for the detail screens.
Use German light mode. Keep the native map credits visible. Exclude private
addresses from the capture data. Check the home screen values against the lists.

The current captures use sample data for 24 September 2027 and generated
editorial photos. The decorative route connects the six pins. The geometry
in `moers.svg` comes from the ATKIS Basis-DLM of
[Geobasis NRW](https://www.bezreg-koeln.nrw.de/system/files/media/document/file/lizenzbedingungen_geobasis_nrw.pdf).
