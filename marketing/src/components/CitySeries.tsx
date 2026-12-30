import { loadFont } from "@remotion/fonts";
import { AbsoluteFill, staticFile } from "remotion";
import { citySeriesCopy } from "../i18n/translations";
import { cityFrames } from "../city-frames";
import { CityDeviceFrame } from "./CityDeviceFrame";
import { cityCapturePath, cityTopics, topicsForDevice, type CityDevice } from "../city-devices";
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

// Coordinates use a 1080-unit panel on both platforms.
type Slide = {
  topic: keyof typeof citySeriesCopy;
  angle: number;
  font: number;
  pinX: number;
  pinY: number;
  center?: boolean;
  bottom?: boolean;
  label?: string;
  iphone: Frame;
  android: Frame;
};

const citySlides: Slide[] = [
  {
    topic: "home",
    angle: 0,
    font: 120,
    pinX: 904,
    pinY: 393,
    label: "Altmarkt",
    iphone: { width: 858, top: 519 },
    android: { width: 858, top: 519 },
  },
  {
    topic: "events",
    angle: 3.5,
    font: 129,
    pinX: 153,
    pinY: 351,
    iphone: { width: 870, top: 488 },
    android: { width: 870, top: 488 },
  },
  {
    topic: "parking",
    angle: 0,
    font: 127,
    pinX: 911,
    pinY: 426,
    label: "Bahnhof Moers",
    iphone: { width: 842, top: 515 },
    android: { width: 634, top: 515 },
    center: true,
  },
  {
    topic: "rubbish",
    angle: -2.5,
    font: 110,
    pinX: 164,
    pinY: 185,
    iphone: { width: 866, top: 82 },
    android: { width: 654, top: 82 },
    center: true,
    bottom: true,
  },
  {
    topic: "news",
    angle: -1.5,
    font: 129,
    pinX: 910,
    pinY: 348,
    iphone: { width: 910, top: 449 },
    android: { width: 880, top: 500 },
  },
  {
    topic: "fuel",
    angle: 1.5,
    font: 120,
    pinX: 180,
    pinY: 405,
    iphone: { width: 856, top: 481 },
    android: { width: 650, top: 481 },
  },
];
const shadow =
  "drop-shadow(0 9px 9px #0a0a131f) drop-shadow(0 32px 36px #0a0a133d)";

// Reserve the headline and pin area, then fit the complete device in the
// remaining space using the original PNG aspect ratio.
function frameFor(slide: Slide, device: CityDevice, height: number): Frame {
  if (device === "android") return slide.android;
  const frame = cityFrames[device];
  const wide = device === "duo-inner";
  const tablet = device === "ipad-13" || device === "duo-outer";
  let top = slide.iphone.top;
  let bottom = slide.bottom ? 464 : 68;
  if (wide) {
    top = slide.bottom ? 24 : 216;
    bottom = slide.bottom ? 216 : 24;
  } else if (tablet) {
    top = slide.bottom ? 42 : slide.label ? 425 : 337;
    bottom = slide.bottom ? 375 : 42;
  }
  const available = (height - top - bottom) * frame.width / frame.height;
  return { width: Math.floor(Math.min(available, wide || tablet ? 980 : slide.iphone.width)), top };
}

export const CitySeries = ({
  device,
  palette = defaultCityPalette,
}: { device: CityDevice; palette?: CityPalette }) => {
  const { screenshotSize } = useScreenshotContext();
  const scale = screenshotSize.width / panelWidth;
  const height = Math.ceil(screenshotSize.height / scale);
  const topics = topicsForDevice(device);
  const start = cityTopics.indexOf(topics[0]);
  const wide = device === "duo-inner";
  const tablet = device === "ipad-13" || device === "duo-outer";
  const headingScale = wide ? 0.62 : tablet ? 0.81 : 1;
  const colors = cityColors[palette];
  return (
    <AbsoluteFill style={{ overflow: "hidden" }}>
      <div
        style={{
          position: "absolute",
          width: panelWidth * citySlides.length,
          left: -start * screenshotSize.width,
          height,
          transformOrigin: "top left",
          transform: `scale(${scale})`,
          fontFamily: "Inter, sans-serif",
        }}
      >
        <CityPanorama height={height} colors={colors} />
        {citySlides.map((slide, index) => {
          const { topic, angle, font, center, bottom, label } = slide;
          if (!topics.includes(topic)) return null;
          const dark = colors.dark === (center ? "center" : "sides");
          const pinX = wide && topic === "fuel" ? 140 : slide.pinX;
          const pinY = bottom ? height - slide.pinY * headingScale : wide ? 178 : slide.pinY * headingScale;
          const src = `mein-moers/${cityCapturePath(device, topic)}`;
          const { width: phoneWidth, top } = frameFor(slide, device, height);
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
                  top: bottom ? height - (wide ? 191 : 414 * headingScale) : (wide ? 25 : 105 * headingScale),
                  textAlign: pinX < panelWidth / 2 ? "right" : "left",
                  fontSize: font * headingScale,
                  fontWeight: 690,
                  lineHeight: 1.08,
                  letterSpacing: "-.049em",
                  color: dark ? "white" : colors.ink,
                }}
              >
                {citySeriesCopy[topic].split("\n").map((line, i) => (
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
                  {label}
                </div>
              )}
            </div>
          );
        })}
      </div>
    </AbsoluteFill>
  );
};
