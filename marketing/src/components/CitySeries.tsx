import { loadFont } from "@remotion/fonts";
import { AbsoluteFill, staticFile } from "remotion";
import { citySeriesCopy } from "../i18n/translations";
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

// Coordinates use a 1080-unit panel on both platforms. Frame crops are art
// directed separately so app content and the native credits stay readable.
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
    iphone: { width: 987, top: 599 },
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

// Keep the full calendar and parking map in the frame even on short displays.
const seFrames: Record<Slide["topic"], Frame> = {
  home: { width: 685, top: 468 },
  events: { width: 675, top: 448 },
  parking: { width: 654, top: 497 },
  rubbish: { width: 655, top: 65 },
  news: { width: 881, top: 455 },
  fuel: { width: 682, top: 454 },
};

function frameFor(slide: Slide, device: CityDevice, height: number): Frame {
  if (device === "android") return slide.android;
  if (device === "iphone-se") return seFrames[slide.topic];
  if (device === "duo-inner") {
    return slide.bottom ? { width: 718, top: 24 } : { width: 708, top: 216 };
  }
  if (device.startsWith("ipad") || device === "duo-outer") {
    const top = slide.bottom ? 38 : slide.label ? 422 : 346;
    if (device.startsWith("ipad")) {
      if (slide.topic === "home") return { width: 970, top };
      if (slide.topic === "news") return { width: 942, top };
      if (slide.topic === "events" || slide.topic === "parking") return { width: 916, top };
    }
    const available = height - top - (slide.bottom ? 348 : 65);
    const aspect = device === "ipad-13" ? 1.305 : 1.43;
    return { width: Math.floor(available / aspect), top };
  }
  return slide.iphone;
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
  const tablet = device.startsWith("ipad") || device === "duo-outer";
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
                    transform: `rotate(${angle}deg)`,
                    filter: shadow,
                  }}
                >
                  <CityDeviceFrame device={device} src={src} />
                </div>
              )}
              {device.startsWith("ipad") && topic === "home" && (
                <div style={{
                  position: "absolute",
                  left: 80,
                  // The 11-inch dashboard wraps the parking card to a second row.
                  top: height - (device === "ipad-13" ? 582 : 481),
                  width: 920,
                  transform: "rotate(-2.5deg)",
                  filter: shadow,
                }}>
                  <CityDeviceFrame device={device} src={`mein-moers/${cityCapturePath(device, "news")}`} />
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
