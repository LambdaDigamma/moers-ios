import {
  iPadPro13M4,
  iPhone17Pro,
  iPhone17ProMaxNative,
  iPhoneDuoInner,
  iPhoneDuoOuter,
  type ScreenshotSize,
} from "./apple-screenshot-sizes";

export const cityTopics = ["home", "events", "parking", "rubbish", "news", "fuel"] as const;
export type CityTopic = (typeof cityTopics)[number];

// The two Duo displays form one ordered set in App Store Connect.
export const cityDevices = {
  iphone: { model: iPhone17Pro.name, size: iPhone17Pro.portrait, slot: "APP_IPHONE_61" },
  android: {
    model: "Marketing_Pixel_10_Pro",
    size: { width: 1080, height: 1920, orientation: "portrait" },
    slot: "phoneScreenshots",
  },
  "iphone-17-pro-max": {
    model: iPhone17ProMaxNative.name,
    size: iPhone17ProMaxNative.portrait,
    slot: "APP_IPHONE_67",
  },
  "ipad-13": { model: "iPad Pro 13-inch (M4)", size: iPadPro13M4.portrait, slot: "APP_IPAD_PRO_3GEN_129" },
  "duo-outer": { model: "iPhone Duo", size: iPhoneDuoOuter.portrait, slot: "APP_IPHONE_DUO" },
  "duo-inner": { model: "iPhone Duo", size: iPhoneDuoInner.landscape, slot: "APP_IPHONE_DUO" },
} satisfies Record<string, { model: string; size: ScreenshotSize; slot: string }>;

export type CityDevice = keyof typeof cityDevices;
export type CityAppleDevice = Exclude<CityDevice, "android">;
export const cityDeviceKeys = Object.keys(cityDevices) as CityDevice[];

// Keep the medium iPhone available for design previews and as a separate
// upload only when App Store Connect requires it.
export function cityStoreDevices(args: string[] = []) {
  return cityDeviceKeys.filter((key) => {
    if (key === "android") return !args.includes("--ios-only");
    if (key === "iphone") return args.includes("--include-medium");
    return true;
  });
}

export function topicsForDevice(key: CityDevice): readonly CityTopic[] {
  if (key === "duo-outer") return cityTopics.slice(0, 3);
  if (key === "duo-inner") return cityTopics.slice(3);
  return cityTopics;
}

export function cityCapturePath(key: CityDevice, topic: CityTopic) {
  // The initial two home screens are shared with the design explorations.
  if (topic === "home" && (key === "iphone" || key === "android")) return `${key}.png`;
  return `${key}/${topic}.png`;
}
