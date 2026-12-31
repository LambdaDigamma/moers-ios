import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";

const marketing = path.resolve(__dirname, "../..");
const ios = path.resolve(marketing, "../ios/Moers/Assets");
const android = path.resolve(marketing, "../android/city/src/main/res");
const output = path.join(marketing, "out/mein-moers-mattglas");
const icon = path.join(ios, "MeinMoers.icon");
const inApp = path.join(ios, "Assets.xcassets/MoersAppIcon.imageset");
const ictool = process.env.ICTOOL ?? path.resolve(
  execFileSync("xcode-select", ["-p"], { encoding: "utf8" }).trim(),
  "../Applications/Icon Composer.app/Contents/Executables/ictool",
);

type Fill = { appearance?: string; value: { "linear-gradient": string[] } };
type Paint = { "fill-specializations": Fill[] };
type Layer = Paint & { "image-name": string };
const document: Paint & { groups: { name: string; layers: Layer[] }[] } =
  JSON.parse(readFileSync(path.join(icon, "icon.json"), "utf8"));

function layer(name: string) {
  const match = document.groups.find((group) => group.name === name)?.layers[0];
  if (!match) throw new Error("Missing Icon Composer layer " + name);
  const svg = readFileSync(path.join(icon, "Assets", match["image-name"]), "utf8");
  const paths = svg.match(/<path\b[^>]*\/>/g);
  if (!paths?.length) throw new Error("Missing vector paths for " + name);
  return { ...match, paths };
}

const crest = layer("Wappen");
const plate = layer("Mattglas");
const streets = layer("Innenstadt");
const densities = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
mkdirSync(output, { recursive: true });

function raster(svg: string, side: number) {
  return execFileSync("rsvg-convert", ["-w", String(side), "-h", String(side)], {
    input: svg, maxBuffer: 8 * 1024 * 1024,
  });
}

function webp(png: Buffer, file: string, side: number) {
  mkdirSync(path.dirname(file), { recursive: true });
  execFileSync("magick", ["png:-", "-resize", side + "x" + side, "-strip",
    "-define", "webp:lossless=true", file], { input: png });
}

// Fit the 1024-unit design inside the 72 dp viewport of the 108 dp adaptive layers.
function svg(body: string, adaptive = false) {
  const box = adaptive ? "-256 -256 1536 1536" : "0 0 1024 1024";
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${box}">${body}</svg>`;
}

for (const mode of ["Default", "Dark"]) {
  const dark = mode === "Dark";
  const suffix = dark ? "-dark" : "";
  for (const scale of [1, 2, 3]) {
    const file = path.join(inApp, `MoersAppIcon${suffix}@${scale}x.png`);
    const size = String(scale * 128);
    execFileSync(ictool, [icon, "--export-image", "--output-file", file, "--platform", "iOS",
      "--rendition", mode, "--width", size, "--height", size, "--scale", "1", "--design-generation", "27"]);
  }

  function gradient(id: string, paint: Paint) {
    const fill = paint["fill-specializations"].find((f) => f.appearance === (dark ? "dark" : undefined));
    if (!fill) throw new Error("Missing " + mode + " gradient for " + id);
    const stops = fill.value["linear-gradient"].map((color, i) => {
      const rgb = color.replace(/^srgb:/, "").split(",").slice(0, 3).map((v) => Math.round(+v * 255));
      return `<stop offset="${i}" stop-color="rgb(${rgb.join(",")})"/>`;
    });
    return `<linearGradient id="${id}" x1="48%" x2="53%" y1="0%" y2="100%">${stops.join("")}</linearGradient>`;
  }

  const background = `<defs>${gradient("base", document)}${gradient("roads", streets)}</defs>
    <rect x="-256" y="-256" width="1536" height="1536" fill="url(#base)"/>
    ${streets.paths.join("").replace(/stroke="white"/g, 'stroke="url(#roads)"')}`;
  const foreground = `<defs>${gradient("plate", plate)}${gradient("crest", crest)}
      <filter id="shadow" x="-25%" y="-25%" width="150%" height="150%">
        <feGaussianBlur in="SourceAlpha" stdDeviation="17"/><feOffset dy="12"/>
        <feComponentTransfer><feFuncA type="linear" slope=".24"/></feComponentTransfer>
        <feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge>
      </filter></defs>
    <g fill="url(#plate)" filter="url(#shadow)" stroke="white" stroke-opacity=".45" stroke-width="2.8" opacity=".87">${plate.paths.join("")}</g>
    <g fill="url(#crest)">${crest.paths.join("")}</g>`;
  const round = svg(`<clipPath id="round"><circle cx="512" cy="512" r="512"/></clipPath>
    <g clip-path="url(#round)">${background}${foreground}</g>`);
  const qualifier = dark ? "-night" : "";
  const preview = raster(round, 640);
  const front = raster(svg(foreground, true), 432);
  const back = raster(svg(background, true), 432);
  writeFileSync(path.join(android, "drawable" + qualifier, "onboarding_logo.png"), preview);
  webp(back, path.join(android, "drawable" + qualifier + "-xxxhdpi/ic_launcher_background.webp"), 432);
  for (const [density, factor] of Object.entries(densities)) {
    const dir = path.join(android, "mipmap" + qualifier + "-" + density);
    webp(front, path.join(dir, "ic_launcher_foreground.webp"), 108 * factor);
    if (!dark) webp(preview, path.join(dir, "ic_launcher_round.webp"), 48 * factor);
  }
  if (!dark) {
    // Google Play supplies its own mask. Export the entire square.
    const playIcon = path.join(output, "Mattglas-Google-Play.png");
    execFileSync("magick", ["png:-", "-colorspace", "sRGB", "-resize", "512x512", "-alpha", "on",
      "-depth", "8", "-define", "png:exclude-chunks=date,time", "png32:" + playIcon],
    { input: raster(svg(background + foreground), 1024) });
    for (const locale of ["de-DE", "en-US"]) {
      const images = path.resolve(marketing, "../android/city/fastlane/metadata/android", locale, "images");
      mkdirSync(images, { recursive: true });
      copyFileSync(playIcon, path.join(images, "icon.png"));
    }
  }
}

const paths = crest.paths.map((p) => {
  const data = p.match(/\bd="([^"]+)"/)?.[1];
  if (!data) throw new Error("Missing path in the monochrome crest.");
  const rule = p.includes('fill-rule="evenodd"') ? "evenOdd" : "nonZero";
  return `        <path android:fillColor="#FFFFFFFF" android:fillType="${rule}" android:pathData="${data}"/>`;
});
writeFileSync(path.join(android, "drawable/monochromatic.xml"), `<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="1536" android:viewportHeight="1536">
    <group android:translateX="256" android:translateY="256">
${paths.join("\n")}
    </group>
</vector>
`);
