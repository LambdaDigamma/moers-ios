import { createHash } from "node:crypto";
import { copyFileSync, existsSync, mkdirSync, readFileSync } from "node:fs";
import path from "node:path";
import { cityFrames } from "../city-frames";
import { assertPngSize } from "./city-captures";

const original = "1129243087c318fdb993ee64fe1e0df6db27b33d1d8176cd9f4be59a88925145";

// Import only the closed portrait bezel for the city app.
export function prepareCityDuoFrames(
  frames = path.resolve(__dirname, "../../public/frames"),
  source = process.env.MOERS_DUO_PNG_DIR ?? "/Volumes/Bezel-iPhone-Duo/PNG",
) {
  const { file, width, height } = cityFrames["duo-outer"];
  const destination = path.join(frames, file);
  const input = existsSync(destination) ? destination : path.join(source, path.basename(file));
  if (!existsSync(input)) {
    throw new Error(`Missing ${file}. Mount Bezel-iPhone-Duo or set MOERS_DUO_PNG_DIR to its PNG folder.`);
  }
  assertPngSize(input, width, height);
  if (createHash("sha256").update(readFileSync(input)).digest("hex") !== original) {
    throw new Error(`Check the original Star White bezel and display opening before using ${input}.`);
  }
  if (input !== destination) {
    mkdirSync(path.dirname(destination), { recursive: true });
    copyFileSync(input, destination);
  }
}
