import type { CityAppleDevice } from "./city-devices";

// The PNGs contain a transparent, centered opening at the native display size.
// The clip sits under the bezel so the corners of a rectangular capture cannot
// extend past the device. The closed Duo has a square edge along the hinge.
export const cityFrames = {
  iphone: {
    file: "iPhone 17 Pro/iPhone 17 Pro - Silver - Portrait.png",
    width: 1350,
    height: 2760,
    radius: 185,
  },
  "iphone-17-pro-max": {
    file: "iPhone 17 Pro Max/iPhone 17 Pro Max - Silver - Portrait.png",
    width: 1470,
    height: 3000,
    radius: 190,
  },
  "ipad-13": {
    file: "iPad Pro 13 - M4/iPad Pro 13 - M4 - Space Gray - Portrait.png",
    width: 2300,
    height: 3000,
    radius: 44,
  },
  "duo-outer": {
    file: "iPhone Duo/iPhone Duo - Star White - Outer Closed Portrait.png",
    width: 1574,
    height: 2194,
    radius: 170,
  },
  "duo-inner": {
    file: "iPhone Duo/iPhone Duo - Star White - Inner Open Landscape.png",
    width: 3093,
    height: 2247,
    radius: 145,
  },
} satisfies Record<CityAppleDevice, { file: string; width: number; height: number; radius: number }>;
