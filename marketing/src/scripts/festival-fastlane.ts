import { execFileSync } from "node:child_process";
import { copyFileSync, existsSync, mkdirSync } from "node:fs";
import path from "node:path";
import type { Locale } from "../i18n/translations";

const targets: Record<Locale, string[]> = {
  "de-DE": ["de-DE"],
  "en-US": ["en-US", "en-GB"],
};

export function copyFestivalScreenshots(
  locale: Locale,
  files: string[],
  metadataRoot: string,
) {
  for (const language of targets[locale]) {
    const directory = path.join(
      metadataRoot,
      language,
      "images",
      "phoneScreenshots",
    );
    mkdirSync(directory, { recursive: true });
    files.forEach((file, index) => {
      const destination = path.join(directory, `${index + 1}_${language}.png`);
      // ImageMagick adds a new PNG timestamp even when all pixels are identical.
      if (existsSync(destination)) {
        const [before, after] = execFileSync(
          "magick",
          ["identify", "-format", "%wx%h:%#\n", destination, file],
          { encoding: "utf8" },
        )
          .trim()
          .split("\n");
        if (before === after) return;
      }
      copyFileSync(file, destination);
    });
  }
}
