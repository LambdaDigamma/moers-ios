import { execFileSync } from "node:child_process";
import assert from "node:assert/strict";
import {
  mkdtempSync,
  readFileSync,
  readdirSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { test } from "node:test";
import { copyFestivalScreenshots } from "./festival-fastlane";

test("English updates both Play locales and preserves German screenshots and store text", (t) => {
  const root = mkdtempSync(path.join(tmpdir(), "festival-play-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const files = ["map.png", "info.png"].map((name) => path.join(root, name));
  const metadata = path.join(root, "metadata");
  const render = (text: string) => {
    files.forEach((file) => writeFileSync(file, text + path.basename(file)));
  };

  render("DE ");
  copyFestivalScreenshots("de-DE", files, metadata);
  assert.deepEqual(readdirSync(metadata), ["de-DE"]);
  const title = path.join(metadata, "de-DE", "title.txt");
  writeFileSync(title, "moers festival");
  render("EN ");
  copyFestivalScreenshots("en-US", files, metadata);

  for (const tag of ["de-DE", "en-US", "en-GB"]) {
    const directory = path.join(metadata, tag, "images", "phoneScreenshots");
    const names = readdirSync(directory).sort();
    assert.deepEqual(names, [`1_${tag}.png`, `2_${tag}.png`]);
    const prefix = tag === "de-DE" ? "DE " : "EN ";
    assert.deepEqual(
      names.map((name) => readFileSync(path.join(directory, name), "utf8")),
      [prefix + "map.png", prefix + "info.png"],
    );
  }
  assert.equal(readFileSync(title, "utf8"), "moers festival");
});

test("re-export preserves identical pixels and replaces a changed image", (t) => {
  const root = mkdtempSync(path.join(tmpdir(), "festival-play-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const file = path.join(root, "preview.png");
  const target = path.join(root, "de-DE/images/phoneScreenshots/1_de-DE.png");
  const render = (color: string, label: string) => {
    execFileSync("magick", [
      "-size",
      "2x2",
      "xc:" + color,
      "-set",
      "comment",
      label,
      file,
    ]);
    copyFestivalScreenshots("de-DE", [file], root);
  };
  render("red", "original");
  const first = readFileSync(target);
  render("red", "different metadata");
  assert.notDeepEqual(readFileSync(file), first);
  assert.deepEqual(readFileSync(target), first);
  render("blue", "updated");
  assert.deepEqual(readFileSync(target), readFileSync(file));
});
