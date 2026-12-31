import { readFileSync } from "node:fs";
import path from "node:path";
import { cityCapturePath, cityDeviceKeys, cityDevices, cityTopics, type CityDevice } from "../city-devices";
import type { Locale } from "../i18n/translations";

export function assertPngSize(file: string, width: number, height: number, opaque = false) {
  const data = readFileSync(file);
  if (data.toString("hex", 0, 8) !== "89504e470d0a1a0a" || data.toString("ascii", 12, 16) !== "IHDR") {
    throw new Error(`Invalid PNG: ${file}`);
  }
  const actual = [data.readUInt32BE(16), data.readUInt32BE(20)];
  if (actual[0] !== width || actual[1] !== height) {
    throw new Error(`${file}: expected ${width}×${height}, got ${actual.join("×")}`);
  }
  if (opaque && (data[24] !== 8 || data[25] !== 2)) {
    throw new Error(`${file}: expected opaque 8-bit RGB`);
  }
}

export function assertNativeCapture(file: string, key: CityDevice) {
  const size = key === "android" ? { width: 1280, height: 2856 } : cityDevices[key].size;
  assertPngSize(file, size.width, size.height);
}

export function checkCityCaptures(directory: string, devices = cityDeviceKeys, locale: Locale = "de-DE") {
  for (const key of devices) {
    for (const topic of cityTopics) {
      assertNativeCapture(path.join(directory, cityCapturePath(key, topic, locale)), key);
    }
  }
}
