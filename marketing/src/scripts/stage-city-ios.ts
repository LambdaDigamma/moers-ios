import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync } from "node:fs";
import path from "node:path";
import { assertPngSize } from "./city-captures";
import { cityAppleSets } from "./city-fastlane";
import { cityArguments } from "./city-locale";

// Keep exports for other apps, locales and retired sizes out of each ASC set.
const marketing = path.resolve(__dirname, "../..");
const { args, locale } = cityArguments(process.argv.slice(2));
const source = path.resolve(marketing, "../ios/fastlane/snapshots", locale);
const slots = cityAppleSets(args);
const root = path.join(marketing, "out/city-upload");
mkdirSync(root, { recursive: true });
// Never reuse a previous upload folder. It may still include retired sets.
const target = path.join(mkdtempSync(path.join(root, "run-")), locale);

for (const [slot, files] of slots) {
  const directory = path.join(target, slot);
  mkdirSync(directory, { recursive: true });
  const names = files.map(({ name }) => name);
  for (const { name, width, height } of files) {
    assertPngSize(path.join(source, name), width, height, true);
    copyFileSync(path.join(source, name), path.join(directory, name));
  }
  const validation = JSON.parse(execFileSync("asc", [
    "screenshots", "validate", "--device-type", slot, "--expect", "6",
    "--path", directory, "--output", "json",
  ], { encoding: "utf8" }));
  const order = validation.files.map((file: { fileName: string }) => file.fileName);
  if (validation.readyFiles !== 6 || names.join("\n") !== order.join("\n")) {
    throw new Error(`Check the ASC screenshot order for ${slot}: ${order.join(", ")}`);
  }
  console.error(`${slot}: 6 screenshots verified in store order.`);
}
// Only print a usable directory to stdout when all validation checks passed.
console.log(target);
