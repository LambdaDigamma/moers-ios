import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import path from "node:path";
import { cityCapturePath, cityDeviceKeys, cityDevices, topicsForDevice, type CityDevice } from "../city-devices";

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
  // XCUIScreen on iOS 27.3 stores the open Duo raster rotated with EXIF 6,
  // rounded to even dimensions. Remotion applies the orientation of the source.
  if (key === "duo-inner") {
    const orientation = execFileSync("magick", ["identify", "-format", "%[orientation]", file], {
      encoding: "utf8",
    });
    if (orientation === "RightTop") return assertPngSize(file, 2006, 2852);
  }
  const size = key === "android" ? { width: 1280, height: 2856 } : cityDevices[key].size;
  assertPngSize(file, size.width, size.height);
}

export function checkCityCaptures(directory: string, devices = cityDeviceKeys) {
  for (const key of devices) {
    for (const topic of topicsForDevice(key)) {
      assertNativeCapture(path.join(directory, cityCapturePath(key, topic)), key);
    }
  }
}
