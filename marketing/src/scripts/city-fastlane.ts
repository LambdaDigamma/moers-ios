import { copyFileSync, mkdirSync } from "node:fs";
import path from "node:path";
import { cityDevices, cityStoreDevices, cityTopics, topicsForDevice, type CityDevice, type CityTopic } from "../city-devices";
import { assertPngSize } from "./city-captures";

export function cityStoreName(key: CityDevice, topic: CityTopic) {
  const index = cityTopics.indexOf(topic);
  if (key === "android") return `${index + 1}_de-DE.png`;
  const display = key.startsWith("duo-") ? key.slice(4) + "-" : "";
  return `${cityDevices[key].model}-${index}-${display}${topic}.png`;
}

// Group both Duo orientations into one ordered App Store Connect set.
export function cityAppleSets(args: string[]) {
  const slots = new Map<string, { name: string; width: number; height: number }[]>();
  for (const key of cityStoreDevices(args)) {
    if (key === "android") continue;
    const { size, slot } = cityDevices[key];
    const files = slots.get(slot) ?? [];
    for (const topic of topicsForDevice(key)) {
      files.push({ name: cityStoreName(key, topic), width: size.width, height: size.height });
    }
    slots.set(slot, files);
  }
  return slots;
}

export function cityStoreFile(repo: string, key: CityDevice, topic: CityTopic) {
  const directory = key === "android"
    ? "android/city/fastlane/metadata/android/de-DE/images/phoneScreenshots"
    : "ios/fastlane/snapshots/de-DE";
  return path.join(repo, directory, cityStoreName(key, topic));
}

export function copyCityScreenshots(
  source: string,
  repo: string,
  collections: { name: string; device: CityDevice }[],
) {
  const files = collections.flatMap(({ name, device }) => {
    const { width, height } = cityDevices[device].size;
    return topicsForDevice(device).map((topic, index) => {
      const file = path.join(source, name, String(index + 1).padStart(2, "0") + ".png");
      assertPngSize(file, width, height, true);
      return { file, destination: cityStoreFile(repo, device, topic) };
    });
  });
  // Verify every rendered panel before touching either store directory.
  for (const { file, destination } of files) {
    mkdirSync(path.dirname(destination), { recursive: true });
    copyFileSync(file, destination);
  }
  console.log(`Verified and copied ${files.length} German Fastlane screenshots.`);
}
