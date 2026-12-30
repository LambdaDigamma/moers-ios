import { loadFont } from "@remotion/fonts";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { citySeriesCopy } from "../i18n/translations";
import { IPhone17ProFrame } from "./PhoneFrame";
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

export const citySlides: Slide[] = [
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
type SeriesProps = { palette?: CityPalette };
const CitySeries = ({
  android,
  palette = defaultCityPalette,
}: SeriesProps & { android: boolean }) => {
  const { screenshotSize, totalScreens } = useScreenshotContext();
  const scale = screenshotSize.width / panelWidth;
  // Cover the last pixel row even when the device scale is fractional.
  const height = Math.ceil(screenshotSize.height / scale);
  const platform = android ? "android" : "iphone";
  const colors = cityColors[palette];
  return (
    <AbsoluteFill style={{ overflow: "hidden" }}>
      <div
        style={{
          position: "absolute",
          width: panelWidth * totalScreens,
          height,
          transformOrigin: "top left",
          transform: `scale(${scale})`,
          fontFamily: "Inter, sans-serif",
        }}
      >
        <CityPanorama height={height} colors={colors} />
        {citySlides.map((slide, index) => {
          const { topic, angle, font, pinX, center, bottom, label } = slide;
          const dark = colors.dark === (center ? "center" : "sides");
          const pinY = bottom ? height - slide.pinY : slide.pinY;
          const src = `mein-moers/${platform}${topic === "home" ? "" : "/" + topic}.png`;
          const { width: phoneWidth, top } = slide[platform];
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
              {android ? (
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
                  <IPhone17ProFrame>
                    <Img src={staticFile(src)} />
                  </IPhone17ProFrame>
                </div>
              )}
              <div
                style={{
                  position: "absolute",
                  left: 78,
                  right: 78,
                  top: bottom ? height - 414 : 105,
                  textAlign: pinX < panelWidth / 2 ? "right" : "left",
                  fontSize: font,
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
                    fontSize: 30,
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
export const CitySeriesIPhone = (props: SeriesProps) => (
  <CitySeries {...props} android={false} />
);
export const CitySeriesAndroid = (props: SeriesProps) => (
  <CitySeries {...props} android />
);
