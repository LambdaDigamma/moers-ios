import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { test, type TestContext } from "node:test";
import { cityStoreDevices } from "../city-devices";
import { cityFrames } from "../city-frames";
import { assertNativeCapture } from "./city-captures";
import { cityAppleSets, copyCityScreenshots } from "./city-fastlane";
import { prepareCityDuoFrames } from "./city-frames";
import { cityArguments, cityArchiveName } from "./city-locale";

function prepare(t: TestContext) {
  const root = mkdtempSync(path.join(tmpdir(), "city-store-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const render = (name: string, size: string, count: number) => {
    const dir = path.join(root, name);
    mkdirSync(dir, { recursive: true });
    const file = path.join(dir, "01.png");
    execFileSync("magick", ["-size", size, "xc:orange", "PNG24:" + file]);
    for (let i = 2; i <= count; i++) copyFileSync(file, path.join(dir, `0${i}.png`));
    return file;
  };
  return { root, render, ios: path.join(root, "ios/fastlane/snapshots") };
}

test("the store export stages a large iPhone, iPad and six closed Duo panels", () => {
  const slots = cityAppleSets([]);
  assert.deepEqual([...slots.keys()].sort(), ["APP_IPAD_PRO_3GEN_129", "APP_IPHONE_67", "APP_IPHONE_DUO"]);
  assert.equal([...slots.values()].flat().length, 18);
  assert.deepEqual(slots.get("APP_IPHONE_DUO")?.map(({ width, height }) => [width, height]), [
    [1398, 2034], [1398, 2034], [1398, 2034], [1398, 2034], [1398, 2034], [1398, 2034],
  ]);
  assert.ok(cityStoreDevices().includes("android"));
  assert.ok(!cityStoreDevices(["--ios-only"]).includes("android"));
  const extra = cityAppleSets(["--include-medium"]);
  assert.equal(extra.get("APP_IPHONE_61")?.length, 6);
  extra.delete("APP_IPHONE_61");
  assert.deepEqual(extra, slots);
});

test("the Duo export rejects missing artwork and same-size substitute frames", (t) => {
  const { root, render } = prepare(t);
  const frames = path.join(root, "frames");
  const source = path.join(root, "originals");
  assert.throws(() => prepareCityDuoFrames(frames, source), /MOERS_DUO_PNG_DIR/);
  const invalid = render("originals", "1574x2194", 1);
  copyFileSync(invalid, path.join(source, path.basename(cityFrames["duo-outer"].file)));
  assert.throws(() => prepareCityDuoFrames(frames, source), /original Star White bezel/);
});

test("the closed Duo creates one ordered German set and leaves English untouched", (t) => {
  const { root, render, ios } = prepare(t);
  const outer = render("closed", "1398x2034", 6);
  mkdirSync(path.join(ios, "en-US"), { recursive: true });
  const en = path.join(ios, "en-US/iPhone Duo-0-outer-home.png");
  writeFileSync(en, "preserve");
  copyCityScreenshots(root, root, [
    { name: "closed", device: "duo-outer" },
  ]);
  const folder = path.join(ios, "de-DE");
  const files = readdirSync(folder).sort();
  assert.deepEqual(files, [
    "iPhone Duo-0-outer-home.png", "iPhone Duo-1-outer-events.png", "iPhone Duo-2-outer-parking.png",
    "iPhone Duo-3-outer-rubbish.png", "iPhone Duo-4-outer-news.png", "iPhone Duo-5-outer-fuel.png",
  ]);
  assert.deepEqual(readFileSync(path.join(folder, files[2])), readFileSync(outer));
  assert.deepEqual(readFileSync(path.join(folder, files[3])), readFileSync(outer));
  assert.equal(readFileSync(en, "utf8"), "preserve");
});

test("a wrong iPad render prevents overwriting the Android store files", (t) => {
  const { root, render } = prepare(t);
  render("android", "1080x1920", 6);
  render("wrong", "1206x2622", 6);
  const android = path.join(root, "android/city/fastlane/metadata/android/de-DE/images/phoneScreenshots");
  mkdirSync(android, { recursive: true });
  const first = path.join(android, "1_de-DE.png");
  writeFileSync(first, "previous");
  assert.throws(() => copyCityScreenshots(root, root, [
    { name: "android", device: "android" },
    { name: "wrong", device: "ipad-13" },
  ]), /expected 2064×2752/);
  assert.equal(readFileSync(first, "utf8"), "previous");
  assert.deepEqual(readdirSync(android), ["1_de-DE.png"]);
});

test("a landscape capture cannot replace a closed Duo screen", (t) => {
  const { render } = prepare(t);
  const invalid = render("inner", "2853x2007", 1);
  assert.throws(() => assertNativeCapture(invalid, "duo-outer"), /expected 1398×2034/);
});

test("English exports keep the German files on both platforms intact", (t) => {
  const { root, render, ios } = prepare(t);
  render("android", "1080x1920", 6);
  render("closed", "1398x2034", 6);
  const play = path.join(root, "android/city/fastlane/metadata/android");
  const appleHome = path.join(ios, "de-DE/iPhone Duo-0-outer-home.png");
  const playHome = path.join(play, "de-DE/images/phoneScreenshots/1_de-DE.png");
  for (const file of [appleHome, playHome]) {
    mkdirSync(path.dirname(file), { recursive: true });
    writeFileSync(file, "previous");
  }
  copyCityScreenshots(root, root, [
    { name: "android", device: "android" },
    { name: "closed", device: "duo-outer" },
  ], "en-US");
  assert.deepEqual(readdirSync(path.join(play, "en-US/images/phoneScreenshots")).sort(),
    [1, 2, 3, 4, 5, 6].map((n) => `${n}_en-US.png`));
  const duo = readdirSync(path.join(ios, "en-US")).sort();
  assert.equal(duo.length, 6);
  assert.equal(duo[0], "iPhone Duo-0-outer-home.png");
  assert.equal(duo[5], "iPhone Duo-5-outer-fuel.png");
  for (const file of [appleHome, playHome]) assert.equal(readFileSync(file, "utf8"), "previous");
});

test("one locale controls the local capture and archive paths", () => {
  assert.equal(cityArguments([]).locale, "de-DE");
  const { args, locale } = cityArguments(["--skip-build", "-l", "en-US", "duo-outer"]);
  assert.deepEqual(args, ["--skip-build", "duo-outer"]);
  assert.equal(cityArchiveName("store", locale), "store-en-US");
  assert.equal(cityArchiveName("store", "de-DE"), "store");
  assert.throws(() => cityArguments(["--locale"]), /Choose/);
  assert.throws(() => cityArguments(["--locale", "en-GB"]), /Choose/);
  assert.throws(() => cityArguments(["--locale", "de-DE", "-l", "en-US"]), /only once/);
});
