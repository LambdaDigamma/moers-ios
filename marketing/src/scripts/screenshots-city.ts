import { execFileSync } from "node:child_process";
import { cityArguments } from "./city-locale";
import { prepareCityDuoFrames } from "./city-frames";

const { args, locale } = cityArguments(process.argv.slice(2));
if (args.some((arg) => !["--ios-only", "--include-medium"].includes(arg))) {
  throw new Error("Use screenshots:city with --locale de-DE|en-US, --ios-only or --include-medium.");
}

function run(script: string, flags: string[] = []) {
  execFileSync("npm", ["run", script, "--", "--locale", locale, ...flags], { stdio: "inherit" });
}

prepareCityDuoFrames();
run("capture:city:ios", args.filter((arg) => arg !== "--ios-only"));
if (!args.includes("--ios-only")) run("capture:city:android");
run("export:city:fastlane", args);
