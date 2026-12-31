import { mkdirSync } from "node:fs";
import path from "node:path";
import { cityStoreDevices, cityDevices, cityTopics } from "../city-devices";
import { assertPngSize } from "./city-captures";
import { cityStoreFile } from "./city-fastlane";
import { writeCitySeriesFiles } from "./city-series";
import { cityArchiveName, cityArguments } from "./city-locale";

// Use the checked-in store files to reproduce the exact submitted PNGs, even
// if the simulator, map tiles or browser renderer have changed since capture.
const repo = path.resolve(__dirname, "../../..");
const output = path.join(repo, "marketing/out");
const { args, locale } = cityArguments(process.argv.slice(2));
const basename = cityArchiveName("mein-moers-store", locale);
const rows = cityStoreDevices(args).map((key) => {
  const { width, height } = cityDevices[key].size;
  return cityTopics.map((topic) => {
    const file = cityStoreFile(repo, key, topic, locale);
    assertPngSize(file, width, height, true);
    return file;
  });
});
mkdirSync(output, { recursive: true });
writeCitySeriesFiles(output, repo, rows, rows.flat(), basename);
console.log(`Packaged ${rows.flat().length} Fastlane images in ${output}/${basename}.zip`);
