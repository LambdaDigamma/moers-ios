import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, statSync } from "node:fs";
import path from "node:path";
import { cityCapturePath, cityStoreDevices, cityDevices, cityTopics, type CityDevice } from "../city-devices";
import { assertNativeCapture } from "./city-captures";
import { cityArguments } from "./city-locale";

const { args, locale } = cityArguments(process.argv.slice(2));
const [language, region] = locale.split("-");
const marketing = path.resolve(__dirname, "../..");
const root = path.dirname(marketing);
const simctl = (...args: string[]) =>
  execFileSync("xcrun", ["simctl", ...args], { encoding: "utf8" }).trim();

type Simulator = { name: string; udid: string; deviceTypeIdentifier: string; state: string };
type Runtime = {
  identifier: string;
  isAvailable: boolean;
  version: string;
  supportedDeviceTypes: { name: string; identifier: string }[];
};

function simulator(key: CityDevice) {
  const { devices, runtimes } = JSON.parse(simctl("list", "-j")) as {
    devices: Record<string, Simulator[]>;
    runtimes: Runtime[];
  };
  const model = cityDevices[key].model;
  const runtime = runtimes
    .filter((r) => r.isAvailable && r.identifier.includes(".iOS-"))
    .sort((a, b) => b.version.localeCompare(a.version, "en", { numeric: true }))
    .find((r) => r.supportedDeviceTypes.some((type) => type.name === model));
  const type = runtime?.supportedDeviceTypes.find((t) => t.name === model);
  if (!runtime || !type) throw new Error(`Install a simulator runtime that supports ${model}.`);
  const name = `Mein Moers Store - ${key === "duo-outer" ? "duo" : key}`;
  const existing = devices[runtime.identifier]?.find((d) => d.name === name);
  if (existing && existing.deviceTypeIdentifier !== type.identifier) {
    throw new Error(`${name} must be a ${model} simulator.`);
  }
  return {
    id: existing?.udid ?? simctl("create", name, type.identifier, runtime.identifier),
    wasBooted: existing?.state === "Booted",
  };
}

const xcode = (...args: string[]) =>
  execFileSync("xcodebuild", [
    "-project", "ios/Moers.xcodeproj", "-scheme", "Screenshots", "-testPlan", "Screenshots",
    "-configuration", "Debug (Production)", "-disableAutomaticPackageResolution",
    "-parallel-testing-enabled", "NO", "-only-testing:MoersUITests/CityStoreScreenshots",
    "-quiet", ...args,
  ], {
    cwd: root, stdio: "inherit",
    env: { ...process.env, TEST_RUNNER_CITY_SCREENSHOT_LOCALE: locale },
  });

const preview = args.includes("--preview");
const requested = args.filter((arg) => !["--skip-build", "--preview", "--include-medium"].includes(arg));
const selection = requested.includes("iphone") ? [...args, "--include-medium"] : args;
const ios = cityStoreDevices(selection).filter((key) => key !== "android");
if (requested.some((arg) => !ios.some((key) => key === arg))) {
  throw new Error(`Select from ${ios.join(", ")}.`);
}
if (!args.includes("--skip-build")) {
  const first = ios.find((key) => requested.includes(key)) ?? ios[0];
  xcode("-destination", `id=${simulator(first).id}`, "build-for-testing");
}

const copies: [string, string][] = [];
for (const key of ios) {
  if (requested.length && !requested.includes(key)) continue;
  const { id, wasBooted } = simulator(key);
  console.log(`Capturing ${cityDevices[key].model} on ${id}`);
  try {
    simctl("bootstatus", id, "-b");
    if (key.startsWith("ipad")) {
      // iPadOS otherwise displays the Mac's date next to the fixed clock.
      // The simulator applies the Date & Time setting at the next boot.
      simctl("spawn", id, "defaults", "write", "NSGlobalDomain", "StatusBarHidesDate", "-bool", "true");
      simctl("spawn", id, "defaults", "write", "NSGlobalDomain", "AppleLanguages", "-array", locale);
      simctl("spawn", id, "defaults", "write", "NSGlobalDomain", "AppleLocale", "-string", locale.replace("-", "_"));
      simctl("shutdown", id);
      simctl("bootstatus", id, "-b");
    }
    simctl("ui", id, "appearance", "light");
    simctl("ui", id, "content_size", "large");
    simctl("status_bar", id, "override", "--time", "09:41", "--dataNetwork", "wifi",
      "--wifiBars", "3", "--cellularMode", "active", "--cellularBars", "4",
      "--batteryState", "charged", "--batteryLevel", "100");
    const start = Date.now();
    xcode("-destination", `id=${id}`, "-testLanguage", language, "-testRegion", region, "test-without-building");
    for (const topic of cityTopics) {
      const source = path.join(marketing, "out/city-native", locale, key, topic + ".png");
      if (statSync(source).mtimeMs < start) throw new Error(`Stale screenshot: ${source}`);
      assertNativeCapture(source, key);
      copies.push([source, path.join(marketing, "public/mein-moers", cityCapturePath(key, topic, locale))]);
    }
  } finally {
    if (!wasBooted) simctl("shutdown", id);
  }
}

// Do not replace good captures when one of the selected devices failed.
if (!preview) {
  for (const [source, destination] of copies) {
    mkdirSync(path.dirname(destination), { recursive: true });
    copyFileSync(source, destination);
  }
}
console.log(`Verified${preview ? "" : " and copied"} ${copies.length} native iOS screenshots for ${locale}.`);
