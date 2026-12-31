import { execFileSync, spawn } from "node:child_process";
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import path from "node:path";
import { setTimeout as pause } from "node:timers/promises";
import { cityCapturePath, cityDevices, cityTopics, type CityTopic } from "../city-devices";
import { assertNativeCapture } from "./city-captures";
import { cityArguments } from "./city-locale";

const { locale } = cityArguments(process.argv.slice(2));
const marketing = path.resolve(__dirname, "../..");
const root = path.dirname(marketing);
const sdk = process.env.ANDROID_HOME || process.env.ANDROID_SDK_ROOT || path.join(homedir(), "Library/Android/sdk");
const adb = path.join(sdk, "platform-tools/adb");
const emulator = path.join(sdk, "emulator/emulator");
const avd = cityDevices.android.model;
const app = "com.lambdadigamma.moers";
const out = path.join(marketing, "out/city-native", locale, "android");
const fixture = JSON.parse(readFileSync(path.join(marketing, "fixtures/city", locale + ".json"), "utf8")) as {
  events: { name: string }[];
  news: { title: string }[];
};
const expected: Record<CityTopic, string> = {
  home: "Moers", events: fixture.events[0].name, parking: "Kautzstr.",
  rubbish: locale === "en-US" ? "Paper" : "Papiertonne",
  news: fixture.news[0].title, fuel: "Markant",
};

function connected() {
  const list = execFileSync(adb, ["devices"], { encoding: "utf8" });
  return [...list.matchAll(/^(emulator-\d+)\s+/gm)].map((match) => match[1]);
}

function ensureAvd() {
  if (execFileSync(emulator, ["-list-avds"], { encoding: "utf8" }).split(/\r?\n/).includes(avd)) return;
  const abi = process.arch === "arm64" ? "arm64-v8a" : "x86_64";
  const image = "system-images;android-36;google_apis_playstore;" + abi;
  if (!existsSync(path.join(sdk, ...image.split(";")))) throw new Error(`Install the Android system image ${image} first.`);
  execFileSync(path.join(sdk, "cmdline-tools/latest/bin/avdmanager"), [
    "create", "avd", "--name", avd, "--package", image, "--device", "pixel_10_pro",
  ], { input: "no\n" });
}

async function capture() {
  if (!process.argv.includes("--skip-build")) {
    execFileSync("./gradlew", [":moers-android:assembleDebug"], { cwd: root, stdio: "inherit" });
  }
  mkdirSync(out, { recursive: true });
  ensureAvd();
  const previous = new Set(connected());
  // Run a disposable copy. No settings or app data are written back to the AVD.
  const instance = spawn(emulator, [
    "-avd", avd, "-read-only", "-no-window", "-no-snapshot", "-no-audio", "-no-boot-anim",
  ], { stdio: ["ignore", "ignore", "inherit"] });
  let serial: string | undefined;
  const command = (...args: string[]) => {
    if (!serial) throw new Error("Missing marketing emulator");
    return execFileSync(adb, ["-s", serial, ...args], { encoding: "utf8", timeout: 60000 });
  };
  const shell = (...args: string[]) => command("shell", ...args).trim();
  try {
    for (let attempt = 0; attempt < 120; attempt++) {
      if (instance.exitCode !== null) throw new Error(`Emulator exited with ${instance.exitCode}`);
      await pause(1000);
      if (!serial) {
        serial = connected().find((id) => {
          if (previous.has(id)) return false;
          try {
            return execFileSync(adb, ["-s", id, "emu", "avd", "name"], {
              encoding: "utf8", timeout: 3000, stdio: ["ignore", "pipe", "ignore"],
            }).split(/\r?\n/)[0] === avd;
          } catch { return false; }
        });
      }
      if (serial) {
        command("wait-for-device");
        if (shell("getprop", "sys.boot_completed") === "1") break;
      }
    }
    if (!serial || shell("getprop", "sys.boot_completed") !== "1") throw new Error(`Failed to boot ${avd}`);
    console.log(`Capturing on ${avd} (${serial})`);
    shell("wm", "dismiss-keyguard");
    const apk = path.join(root, "android/city/build/outputs/apk/debug/moers-android-debug.apk");
    command("install", "-r", apk);
    shell("cmd", "locale", "set-app-locales", app, "--locales", locale);
    if (!shell("cmd", "locale", "get-app-locales", app).includes(locale)) {
      throw new Error(`Could not set the app language to ${locale}.`);
    }
    shell("cmd", "uimode", "night", "no");
    shell("settings", "put", "system", "font_scale", "1.0");
    shell("settings", "put", "system", "time_12_24", "12");
    const demo = (key: string, ...args: string[]) =>
      shell("am", "broadcast", "--user", "0", "-a", "com.android.systemui.demo", "-e", "command", key, ...args);
    for (const topic of cityTopics) {
      shell("am", "start", "-S", "-W", "-n", app + "/.StoreScreenshotActivity", "--es", "screen", topic);
      let ready = false;
      for (let attempt = 0; attempt < 5; attempt++) {
        await pause(900);
        shell("uiautomator", "dump", "/sdcard/city-screen.xml");
        const tree = shell("cat", "/sdcard/city-screen.xml");
        if (tree.includes(`package="${app}"`) && tree.includes(expected[topic])) {
          ready = true;
          break;
        }
      }
      if (!ready) throw new Error(`Missing ${expected[topic]} on ${topic}`);
      // System UI can restart during cold boot. Set demo mode once the app is visible.
      shell("settings", "put", "global", "sysui_demo_allowed", "1");
      shell("settings", "put", "global", "sysui_tuner_demo_on", "1");
      await pause(500);
      demo("enter");
      demo("clock", "-e", "hhmm", "0941");
      demo("battery", "-e", "level", "100", "-e", "plugged", "false");
      demo("network", "-e", "wifi", "show", "-e", "level", "4", "-e", "fully", "true", "-e", "mobile", "hide");
      demo("notifications", "-e", "visible", "false");
      await pause(500);
      if (shell("settings", "get", "global", "sysui_tuner_demo_on") !== "1") {
        throw new Error(`Android did not enter status bar demo mode on ${topic}.`);
      }
      const file = path.join(out, topic + ".png");
      writeFileSync(file, execFileSync(adb, ["-s", serial, "exec-out", "screencap", "-p"], { maxBuffer: 16 * 1024 * 1024 }));
      assertNativeCapture(file, "android");
      console.log(`Verified ${topic}`);
    }
    if (!process.argv.includes("--preview")) {
      for (const topic of cityTopics) {
        const destination = path.join(marketing, "public/mein-moers", cityCapturePath("android", topic, locale));
        mkdirSync(path.dirname(destination), { recursive: true });
        copyFileSync(path.join(out, topic + ".png"), destination);
      }
    }
  } finally {
    if (serial && instance.exitCode === null) {
      try {
        command("emu", "kill");
        // The next locale can reuse this serial. Let adb remove it from the device list first.
        command("wait-for-disconnect");
      } catch { instance.kill(); }
    } else if (instance.exitCode === null) {
      instance.kill();
    }
  }
}

await capture();
