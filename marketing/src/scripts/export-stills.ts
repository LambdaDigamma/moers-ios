#!/usr/bin/env bun
/**
 * Render the Apple collections or the Android collection and split each canvas into PNGs.
 *
 * Usage:
 *   bun run src/scripts/export-stills.ts [--android | --city | --city-series] [--locale de-DE|en-US] [--out ./out/screenshots]
 *   npm run export:city:series -- --palette neutral --out out/neutral
 *   The series includes two panoramas, a JPG preview and a PNG archive.
 */

import { execFileSync } from "child_process";
import path from "path";
import fs from "fs";
import { writeCitySeriesFiles } from "./city-series";
import { copyCityScreenshots } from "./city-fastlane";
import { checkCityCaptures } from "./city-captures";
import { prepareCityDuoFrames } from "./city-frames";
import { cityStoreDevices } from "../city-devices";
import { cityArchiveName, cityArguments } from "./city-locale";
import { cityPaletteSchema, defaultCityPalette } from "../components/city-palettes";
import { copyFestivalScreenshots } from "./festival-fastlane";
import {
  androidCollection,
  cityCollections,
  cityFastlaneCollections,
  citySeriesCollections,
  INTER_SCREENSHOT_SPACING,
  screenshotCollections,
} from "../Root";

// ── CLI args ──────────────────────────────────────────────────────────────────

const { args, locale } = cityArguments(process.argv.slice(2));
let outDir = "./out/screenshots";

for (let i = 0; i < args.length; i++) {
  if ((args[i] === "--out" || args[i] === "-o") && args[i + 1]) {
    outDir = args[++i];
  }
}

// ── Render all registered compositions ─────────────────────────────────────

const citySeries = args.includes("--city-series");
const cityFastlane = args.includes("--city-fastlane");
const preview = args.includes("--out") || args.includes("-o");
const paletteIndex = args.indexOf("--palette");
if (cityFastlane && (!citySeries || paletteIndex !== -1)) {
  throw new Error("Use export:city:fastlane without a palette for the neutral store set.");
}
const renderProps = citySeries
  ? {
      locale,
      palette: cityPaletteSchema.parse(
        paletteIndex === -1 ? defaultCityPalette : args[paletteIndex + 1],
      ),
    }
  : { locale };
const cityDrafts = args.includes("--city");
if (cityDrafts && locale !== "de-DE") {
  throw new Error("The original Mein Moers home screen drafts are available in de-DE only.");
}
const storeDevices = cityStoreDevices(args);
const selectedCity = cityFastlane
  ? cityFastlaneCollections.filter(({ device }) => storeDevices.includes(device))
  : locale === "en-US"
    ? cityFastlaneCollections.filter(({ device }) => device === "iphone-17-pro-max" || device === "android")
    : citySeriesCollections;
const collections = citySeries
  ? selectedCity
  : cityDrafts
    ? cityCollections
    : args.includes("--android") ? [androidCollection] : screenshotCollections;
if (citySeries) {
  if (cityFastlane) prepareCityDuoFrames();
  checkCityCaptures(path.resolve(__dirname, "../../public/mein-moers"), selectedCity.map((c) => c.device), locale);
}
const localeOutDir = path.join(outDir, locale);
const panoramas: string[] = [];
const singles: string[] = [];

fs.mkdirSync(localeOutDir, { recursive: true });

console.log(`\n🎨 Rendering ${collections.length} compositions for [${locale}]...\n`);

let totalRendered = 0;

for (const collection of collections) {
  const SLOT_WIDTH = collection.screenshotSize.width;
  const SLOT_HEIGHT = collection.screenshotSize.height;
  const NUM_SLOTS = collection.numberOfScreens;
  const SPACING = collection.spacing ?? INTER_SCREENSHOT_SPACING;

  const compositionDir = path.join(localeOutDir, collection.name);
  fs.mkdirSync(compositionDir, { recursive: true });

  const widePng = path.join(compositionDir, "_wide.png");

  console.log(`📐 Rendering ${collection.name} (${SLOT_WIDTH}x${SLOT_HEIGHT}, ${NUM_SLOTS} screens)...`);

  execFileSync(
    "npx",
    [
      "remotion", "still", collection.name, widePng, "--props", JSON.stringify(renderProps),
      // Avoid stale Webpack snapshots between successive city compositions.
      ...(cityFastlane ? ["--bundle-cache=false"] : []),
    ],
    { stdio: "inherit" },
  );

  if (citySeries) {
    // Both the proof and its six slices use the same opaque RGB pixels.
    execFileSync("magick", [widePng, "-alpha", "off", "-strip", widePng]);
  }

  console.log(`✂️  Slicing into ${NUM_SLOTS} screenshots...`);

  const renderedFiles: string[] = [];
  for (let i = 0; i < NUM_SLOTS; i++) {
    const x = i * (SLOT_WIDTH + SPACING);
    const outFile = path.join(compositionDir, `${String(i + 1).padStart(2, "0")}.png`);

    const crop = `${SLOT_WIDTH}x${SLOT_HEIGHT}+${x}+0`;
    // Omit PNG timestamps so the same city render produces a clean Fastlane diff.
    const strip = citySeries ? ["-strip"] : [];
    execFileSync("magick", [widePng, "-crop", crop, "+repage", ...strip, outFile], {
      stdio: "inherit",
    });

    console.log(`  ✅ ${path.basename(outFile)} (x=${x})`);
    renderedFiles.push(outFile);
    totalRendered++;
  }

  // An explicit output directory is for previews only.
  if (collection === androidCollection && !preview) {
    const metadata = path.resolve(__dirname, "../../../android/festival/fastlane/metadata/android");
    copyFestivalScreenshots(locale, renderedFiles, metadata);
    console.log(`Updated Festival Fastlane phone screenshots from ${locale}.`);
  }

  if (citySeries) {
    // The full panorama belongs outside the directory of uploadable singles.
    const panorama = path.join(localeOutDir, collection.name + "-panorama.png");
    fs.renameSync(widePng, panorama);
    panoramas.push(panorama);
    singles.push(...renderedFiles);
  } else {
    fs.unlinkSync(widePng);
  }
}

if (citySeries) {
  writeCitySeriesFiles(
    preview ? outDir : path.dirname(outDir), localeOutDir, panoramas, singles,
    cityArchiveName(cityFastlane ? "mein-moers-fastlane" : "mein-moers-serie", locale),
  );
  if (cityFastlane && !preview) {
    copyCityScreenshots(
      localeOutDir,
      path.resolve(__dirname, "../../.."),
      selectedCity,
      locale,
    );
    console.log(`Updated Mein Moers Fastlane screenshots for ${locale}.`);
  }
}

console.log(`\n🚀 Done! Rendered ${totalRendered} screenshots to ${localeOutDir}\n`);
