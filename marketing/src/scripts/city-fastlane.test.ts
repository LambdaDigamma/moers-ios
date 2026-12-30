import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { test, type TestContext } from "node:test";
import { assertNativeCapture } from "./city-captures";
import { copyCityScreenshots } from "./city-fastlane";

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

test("the two native Duo screens form one ordered set and leave English untouched", (t) => {
  const { root, render, ios } = prepare(t);
  const outer = render("closed", "1398x2034", 3);
  const inner = render("open", "2853x2007", 3);
  mkdirSync(path.join(ios, "en-US"), { recursive: true });
  const en = path.join(ios, "en-US/iPhone Duo-0-outer-home.png");
  writeFileSync(en, "preserve");
  copyCityScreenshots(root, root, [
    { name: "open", device: "duo-inner" },
    { name: "closed", device: "duo-outer" },
  ]);
  const folder = path.join(ios, "de-DE");
  const files = readdirSync(folder).sort();
  assert.deepEqual(files, [
    "iPhone Duo-0-outer-home.png", "iPhone Duo-1-outer-events.png", "iPhone Duo-2-outer-parking.png",
    "iPhone Duo-3-inner-rubbish.png", "iPhone Duo-4-inner-news.png", "iPhone Duo-5-inner-fuel.png",
  ]);
  assert.deepEqual(readFileSync(path.join(folder, files[2])), readFileSync(outer));
  assert.deepEqual(readFileSync(path.join(folder, files[3])), readFileSync(inner));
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

test("an unrotated portrait raster cannot stand in for the open Duo display", (t) => {
  const { render } = prepare(t);
  const invalid = render("missing-orientation", "2006x2852", 1);
  assert.throws(() => assertNativeCapture(invalid, "duo-inner"), /expected 2853×2007/);
});
