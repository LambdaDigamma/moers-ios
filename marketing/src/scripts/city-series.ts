import { execFileSync } from "node:child_process";
import { closeSync, openSync } from "node:fs";
import path from "node:path";

export function writeCitySeriesFiles(
  outputDir: string,
  localeDir: string,
  panoramas: string[],
  singles: string[],
) {
  const base = path.join(outputDir, "mein-moers-serie");
  execFileSync("magick", [
    ...panoramas,
    "-resize", "2880x",
    "-background", "#f7faf6",
    "-gravity", "south",
    "-splice", "0x20",
    "-append",
    "-chop", "0x20",
    "-strip",
    "-sampling-factor", "4:4:4",
    "-quality", "94",
    base + ".jpg",
  ]);

  // Only include the current render. Keep older files and previews out of the ZIP.
  const files = singles.map((file) => path.relative(localeDir, file));
  const zip = openSync(base + ".zip", "w");
  try {
    execFileSync("zip", ["-q", "-X", "-MM", "-", ...files], {
      cwd: localeDir,
      stdio: ["ignore", zip, "inherit"],
    });
  } finally {
    closeSync(zip);
  }
}
