import {
  iPadPro11M4,
  iPadPro13M4,
  iPhone12,
  iPhone12ProMax,
  iPhone17Pro,
  iPhone17ProMaxNative,
  iPhoneDuoInner,
  iPhoneDuoOuter,
  iPhoneSE3rdGen,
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
  "iphone-12-pro-max": { model: iPhone12ProMax.name, size: iPhone12ProMax.portrait, slot: "APP_IPHONE_65" },
  "iphone-12": { model: iPhone12.name, size: iPhone12.portrait, slot: "APP_IPHONE_58" },
  "iphone-se": { model: iPhoneSE3rdGen.name, size: iPhoneSE3rdGen.portrait, slot: "APP_IPHONE_47" },
  "ipad-13": { model: "iPad Pro 13-inch (M4)", size: iPadPro13M4.portrait, slot: "APP_IPAD_PRO_3GEN_129" },
  "ipad-11": { model: "iPad Pro 11-inch (M4)", size: iPadPro11M4.portrait, slot: "APP_IPAD_PRO_3GEN_11" },
  "duo-outer": { model: "iPhone Duo", size: iPhoneDuoOuter.portrait, slot: "APP_IPHONE_DUO" },
  "duo-inner": { model: "iPhone Duo", size: iPhoneDuoInner.landscape, slot: "APP_IPHONE_DUO" },
} satisfies Record<string, { model: string; size: ScreenshotSize; slot: string }>;

export type CityDevice = keyof typeof cityDevices;
export const cityDeviceKeys = Object.keys(cityDevices) as CityDevice[];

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
