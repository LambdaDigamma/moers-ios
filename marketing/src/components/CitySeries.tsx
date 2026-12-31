import { loadFont } from "@remotion/fonts";
import { AbsoluteFill, staticFile } from "remotion";
import { citySeriesCopy, type Locale } from "../i18n/translations";
import { CityDeviceFrame } from "./CityDeviceFrame";
import { cityCapturePath, type CityDevice, type CityTopic } from "../city-devices";
import { PixelFrame } from "./PixelFrame";
import { useScreenshotContext } from "./ScreenshotContext";
import { CityPanorama, panelWidth } from "./CityPanorama";
import { CityPin } from "./CityPin";
import {
  cityColors,
  defaultCityPalette,
  type CityPalette,
} from "./city-palettes";

if (typeof window !== "undefined") {
  void loadFont({
    family: "Inter",
    weight: "100 900",
    url: staticFile("fonts/inter/latin.woff2"),
  });
}

type Frame = { width: number; top: number };

// Each panel is 1080 design units wide. A larger frame can bleed past the
// bottom edge where the last list rows or empty space are secondary.
type Slide = {
  topic: CityTopic;
  angle: number;
  font: number;
  pinX: number;
  pinY: number;
  center?: boolean;
  bottom?: boolean;
  label?: string;
  iphone: Frame;
  android: Frame;
  "duo-outer": Frame;
  "ipad-13": Frame;
};

const citySlides: Slide[] = [
  {
    topic: "home",
    angle: -3,
    font: 120,
    pinX: 904,
    pinY: 393,
    label: "Altmarkt",
    iphone: { width: 844, top: 530 },
    android: { width: 864, top: 534 },
    "duo-outer": { width: 778, top: 440 },
    "ipad-13": { width: 990, top: 438 },
  },
  {
    topic: "events",
    angle: 4,
    font: 129,
    pinX: 153,
    pinY: 351,
    iphone: { width: 991, top: 593 },
    android: { width: 910, top: 489 },
    "duo-outer": { width: 957, top: 359 },
    "ipad-13": { width: 945, top: 359 },
  },
  {
    topic: "parking",
    angle: -3.5,
    font: 127,
    pinX: 911,
    pinY: 426,
    label: "Bahnhof Moers",
    iphone: { width: 841, top: 532 },
    android: { width: 634, top: 535 },
    "duo-outer": { width: 773, top: 441 },
    "ipad-13": { width: 981, top: 441 },
    center: true,
  },
  {
    topic: "rubbish",
    angle: 3.5,
    font: 110,
    pinX: 164,
    pinY: 185,
    iphone: { width: 870, top: 63 },
    android: { width: 654, top: 64 },
    "duo-outer": { width: 792, top: 47 },
    "ipad-13": { width: 750, top: 47 },
    center: true,
    bottom: true,
  },
  {
    topic: "news",
    angle: -4,
    font: 129,
    pinX: 910,
    pinY: 348,
    iphone: { width: 991, top: 589 },
    android: { width: 896, top: 485 },
    "duo-outer": { width: 971, top: 358 },
    "ipad-13": { width: 982, top: 358 },
  },
  {
    topic: "fuel",
    angle: 2.5,
    font: 120,
    pinX: 180,
    pinY: 405,
    iphone: { width: 863, top: 486 },
    android: { width: 650, top: 486 },
    "duo-outer": { width: 815, top: 385 },
    "ipad-13": { width: 780, top: 370 },
  },
];
const shadow =
  "drop-shadow(0 9px 9px #0a0a131f) drop-shadow(0 32px 36px #0a0a133d)";

export const CitySeries = ({
  device,
  palette = defaultCityPalette,
  locale = "de-DE",
}: { device: CityDevice; palette?: CityPalette; locale?: Locale }) => {
  const { screenshotSize } = useScreenshotContext();
  const scale = screenshotSize.width / panelWidth;
  const height = Math.ceil(screenshotSize.height / scale);
  const tablet = device === "ipad-13" || device === "duo-outer";
  const headingScale = tablet ? 0.81 : 1;
  const colors = cityColors[palette];
  return (
    <AbsoluteFill style={{ overflow: "hidden" }}>
      <div
        style={{
          position: "absolute",
          width: panelWidth * citySlides.length,
          height,
          transformOrigin: "top left",
          transform: `scale(${scale})`,
          fontFamily: "Inter, sans-serif",
        }}
      >
        <CityPanorama height={height} colors={colors} />
        {citySlides.map((slide, index) => {
          const { topic, angle, font, center, bottom, label, pinX } = slide;
          const dark = colors.dark === (center ? "center" : "sides");
          const pinY = bottom ? height - slide.pinY * headingScale : slide.pinY * headingScale;
          const src = `mein-moers/${cityCapturePath(device, topic, locale)}`;
          const { width: phoneWidth, top } = slide[device === "iphone-17-pro-max" ? "iphone" : device];
          return (
            <div
              key={topic}
              style={{
                position: "absolute",
                left: index * panelWidth,
                top: 0,
                height,
                width: panelWidth,
              }}
            >
              {device === "android" ? (
                <PixelFrame
                  shadow={shadow}
                  src={src}
                  width={phoneWidth}
                  top={top}
                  angle={angle}
                />
              ) : (
                <div
                  style={{
                    position: "absolute",
                    left: (panelWidth - phoneWidth) / 2,
                    top,
                    width: phoneWidth,
                    transform: `rotate(${angle}deg)`,
                  }}
                >
                  <CityDeviceFrame device={device} src={src} />
                </div>
              )}
              <div
                style={{
                  position: "absolute",
                  left: 78,
                  right: 78,
                  top: bottom ? height - 414 * headingScale : 105 * headingScale,
                  textAlign: pinX < panelWidth / 2 ? "right" : "left",
                  fontSize: font * headingScale,
                  fontWeight: 690,
                  lineHeight: 1.08,
                  letterSpacing: "-.049em",
                  color: dark ? "white" : colors.ink,
                }}
              >
                {citySeriesCopy[locale][topic].split("\n").map((line, i) => (
                  <div
                    key={line}
                    style={{
                      whiteSpace: "nowrap",
                      fontSize: i ? ".935em" : undefined,
                      fontWeight: i ? 535 : undefined,
                      color: i
                        ? dark
                          ? colors.accent
                          : colors.secondary
                        : undefined,
                    }}
                  >
                    {line}
                  </div>
                ))}
              </div>
              <CityPin
                topic={topic}
                x={pinX}
                y={pinY}
                scale={headingScale}
                bright={dark}
                colors={colors}
              />
              {label && (
                <div
                  style={{
                    position: "absolute",
                    left: pinX,
                    top: pinY + 18,
                    transform: "translateX(-50%)",
                    fontWeight: 620,
                    fontSize: tablet ? 26 : 30,
                    letterSpacing: "-.015em",
                    whiteSpace: "nowrap",
                    color: dark ? "white" : colors.ink,
                  }}
                >
                  {locale === "en-US" && topic === "parking" ? "Moers Station" : label}
                </div>
              )}
            </div>
          );
        })}
      </div>
    </AbsoluteFill>
  );
};
