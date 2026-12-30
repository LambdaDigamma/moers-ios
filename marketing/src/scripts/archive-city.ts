import { mkdirSync } from "node:fs";
import path from "node:path";
import { cityStoreDevices, cityDevices, topicsForDevice } from "../city-devices";
import { assertPngSize } from "./city-captures";
import { cityStoreFile } from "./city-fastlane";
import { writeCitySeriesFiles } from "./city-series";

// Use the checked-in store files to reproduce the exact submitted PNGs, even
// if the simulator, map tiles or browser renderer have changed since capture.
const repo = path.resolve(__dirname, "../../..");
const output = path.join(repo, "marketing/out");
const rows = cityStoreDevices(process.argv.slice(2)).map((key) => {
  const { width, height } = cityDevices[key].size;
  return topicsForDevice(key).map((topic) => {
    const file = cityStoreFile(repo, key, topic);
    assertPngSize(file, width, height, true);
    return file;
  });
});
mkdirSync(output, { recursive: true });
writeCitySeriesFiles(output, repo, rows, rows.flat(), "mein-moers-store");
console.log(`Packaged ${rows.flat().length} Fastlane images in ${output}/mein-moers-store.zip`);
