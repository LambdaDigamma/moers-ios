import { copyFileSync, mkdirSync } from "node:fs";
import path from "node:path";
import { cityDevices, cityStoreDevices, cityTopics, type CityDevice, type CityTopic } from "../city-devices";
import { assertPngSize } from "./city-captures";
import type { Locale } from "../i18n/translations";

export function cityStoreName(key: CityDevice, topic: CityTopic, locale: Locale = "de-DE") {
  const index = cityTopics.indexOf(topic);
  if (key === "android") return `${index + 1}_${locale}.png`;
  const display = key === "duo-outer" ? "outer-" : "";
  return `${cityDevices[key].model}-${index}-${display}${topic}.png`;
}

// One ordered six-screenshot set per App Store Connect display type.
export function cityAppleSets(args: string[]) {
  const slots = new Map<string, { name: string; width: number; height: number }[]>();
  for (const key of cityStoreDevices(args)) {
    if (key === "android") continue;
    const { size, slot } = cityDevices[key];
    slots.set(slot, cityTopics.map((topic) => ({ name: cityStoreName(key, topic), width: size.width, height: size.height })));
  }
  return slots;
}

export function cityStoreFile(repo: string, key: CityDevice, topic: CityTopic, locale: Locale = "de-DE") {
  const directory = key === "android"
    ? `android/city/fastlane/metadata/android/${locale}/images/phoneScreenshots`
    : `ios/fastlane/snapshots/${locale}`;
  return path.join(repo, directory, cityStoreName(key, topic, locale));
}

export function copyCityScreenshots(
  source: string,
  repo: string,
  collections: { name: string; device: CityDevice }[],
  locale: Locale = "de-DE",
) {
  const files = collections.flatMap(({ name, device }) => {
    const { width, height } = cityDevices[device].size;
    return cityTopics.map((topic, index) => {
      const file = path.join(source, name, String(index + 1).padStart(2, "0") + ".png");
      assertPngSize(file, width, height, true);
      return { file, destination: cityStoreFile(repo, device, topic, locale) };
    });
  });
  // Verify every rendered panel before touching either store directory.
  for (const { file, destination } of files) {
    mkdirSync(path.dirname(destination), { recursive: true });
    copyFileSync(file, destination);
  }
  console.log(`Verified and copied ${files.length} Fastlane screenshots for ${locale}.`);
}
