import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, readdirSync } from "node:fs";
import path from "node:path";
import { cityDeviceKeys, cityDevices, topicsForDevice } from "../city-devices";
import { assertPngSize } from "./city-captures";
import { cityStoreName } from "./city-fastlane";

// Keep exports for other apps, locales and retired sizes out of each ASC set.
const marketing = path.resolve(__dirname, "../..");
const source = path.resolve(marketing, "../ios/fastlane/snapshots/de-DE");
const target = path.join(marketing, "out/city-upload/de-DE");
const slots = new Map<string, string[]>();
for (const key of cityDeviceKeys) {
  if (key === "android") continue;
  const { size, slot } = cityDevices[key];
  const names = slots.get(slot) ?? [];
  for (const topic of topicsForDevice(key)) {
    const name = cityStoreName(key, topic);
    assertPngSize(path.join(source, name), size.width, size.height, true);
    names.push(name);
  }
  slots.set(slot, names);
}

for (const [slot, names] of slots) {
  const directory = path.join(target, slot);
  mkdirSync(directory, { recursive: true });
  const extra = readdirSync(directory).filter((name) => !names.includes(name));
  if (extra.length) throw new Error(`Unexpected files in ${directory}: ${extra.join(", ")}`);
  for (const name of names) copyFileSync(path.join(source, name), path.join(directory, name));
  const validation = JSON.parse(execFileSync("asc", [
    "screenshots", "validate", "--device-type", slot, "--expect", "6",
    "--path", directory, "--output", "json",
  ], { encoding: "utf8" }));
  const order = validation.files.map((file: { fileName: string }) => file.fileName);
  if (validation.readyFiles !== 6 || names.join("\n") !== order.join("\n")) {
    throw new Error(`Check the ASC screenshot order for ${slot}: ${order.join(", ")}`);
  }
  console.log(`${slot}: 6 screenshots verified in store order.`);
}
console.log(`Prepared ${slots.size} German display sizes in ${target}. No files were uploaded.`);
