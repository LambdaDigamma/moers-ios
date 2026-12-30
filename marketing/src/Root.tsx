import "./index.css";
import { CitySeries } from "./components/CitySeries";
import { cityDeviceKeys, cityDevices, topicsForDevice } from "./city-devices";
import { cityPaletteSchema, defaultCityPalette } from "./components/city-palettes";
import { CityAndroid, CityIPhone, cityDesigns } from "./components/CityDashboard";
import { FestivalAndroid } from "./components/FestivalAndroid";
import React from "react";
import { Still } from "remotion";
import { z, type ZodType } from "zod";
import {
  MoersFestivaliPhone17Pro,
  FestivalPromoSchema,
} from "./components/MoersFestivaliPhone17Pro";
import { MoersFestivaliPadPro13M4 } from "./components/MoersFestivaliPadPro13M4";
import {
  MoersFestivaliPhoneDuoInner,
  MoersFestivaliPhoneDuoOuter,
} from "./components/MoersFestivaliPhoneDuo";
import {
  FestivalInstagramStoryDownload,
  INSTAGRAM_STORY_HEIGHT,
  INSTAGRAM_STORY_WIDTH,
} from "./components/FestivalInstagramStoryDownload";
import {
  FestivalInstagramCarousel,
  FestivalInstagramCarouselSchema,
  INSTAGRAM_CAROUSEL_HEIGHT,
  INSTAGRAM_CAROUSEL_SLIDE_NAMES,
  INSTAGRAM_CAROUSEL_WIDTH,
} from "./components/FestivalInstagramCarousel";
import {
  iPadPro13M4,
  iPhone17Pro,
  iPhone17ProMax,
  iPhoneDuoInner,
  iPhoneDuoOuter,
  ScreenshotSize,
} from "./apple-screenshot-sizes";
import { setRemotionImageLoader } from "./components/PhoneFrame";
import { ScreenshotProvider } from "./components/ScreenshotContext";

setRemotionImageLoader();

type AnyProps = Record<string, unknown>;

type ScreenshotCollection = {
  name: string;
  canvas: React.ComponentType<AnyProps>;
  screenshotSize: ScreenshotSize;
  numberOfScreens: number;
  spacing?: number;
  schema: ZodType<AnyProps>;
  defaultProps: AnyProps;
};

type InstagramCarouselCollection = ScreenshotCollection & {
  slideNames: string[];
};

/** Wraps a canvas with a dead-zone overlay and returns a stable component for use with Remotion Still. */
function toStillComponent(
  canvas: React.ComponentType<AnyProps>,
  screenshotSize: ScreenshotSize,
  numberOfScreens: number,
  spacing: number,
): React.ComponentType<AnyProps> {
  const Canvas = canvas;

  return function WithDeadZone(props: AnyProps) {
    return (
      <ScreenshotProvider
        screenshotSize={screenshotSize}
        spacing={spacing}
        totalScreens={numberOfScreens}
      >
        <div style={{ position: "relative", width: "100%", height: "100%" }}>
          <Canvas {...props} />
          {spacing > 0 &&
            Array.from({ length: numberOfScreens - 1 }, (_, i) => (
              <div
                key={i}
                style={{
                  position: "absolute",
                  top: 0,
                  left: (i + 1) * screenshotSize.width + i * spacing,
                  width: spacing,
                  height: screenshotSize.height,
                  backgroundColor: "rgba(255, 0, 0, 0.4)",
                  pointerEvents: "none",
                }}
              />
            ))}
        </div>
      </ScreenshotProvider>
    );
  };
}

export const INTER_SCREENSHOT_SPACING = 20;

export const screenshotCollections: ScreenshotCollection[] = [
  {
    name: "moers-festival-17-pro",
    canvas: MoersFestivaliPhone17Pro as React.ComponentType<AnyProps>,
    numberOfScreens: 4,
    screenshotSize: iPhone17Pro.portrait,
    schema: FestivalPromoSchema as ZodType<AnyProps>,
    defaultProps: { locale: "de-DE" },
  },
  {
    name: "moers-festival-17-pro-max",
    canvas: MoersFestivaliPhone17Pro as React.ComponentType<AnyProps>,
    numberOfScreens: 4,
    screenshotSize: iPhone17ProMax.portrait,
    schema: FestivalPromoSchema as ZodType<AnyProps>,
    defaultProps: { locale: "de-DE" },
  },
  {
    name: "moers-festival-ipad-pro-13-m4",
    canvas: MoersFestivaliPadPro13M4 as React.ComponentType<AnyProps>,
    numberOfScreens: 3,
    screenshotSize: iPadPro13M4.landscape,
    schema: FestivalPromoSchema as ZodType<AnyProps>,
    defaultProps: { locale: "de-DE" },
  },
  {
    name: "moers-festival-duo-outer",
    canvas: MoersFestivaliPhoneDuoOuter as React.ComponentType<AnyProps>,
    numberOfScreens: 4,
    screenshotSize: iPhoneDuoOuter.portrait,
    schema: FestivalPromoSchema as ZodType<AnyProps>,
    defaultProps: { locale: "de-DE" },
  },
  {
    name: "moers-festival-duo-inner",
    canvas: MoersFestivaliPhoneDuoInner as React.ComponentType<AnyProps>,
    numberOfScreens: 3,
    screenshotSize: iPhoneDuoInner.landscape,
    schema: FestivalPromoSchema as ZodType<AnyProps>,
    defaultProps: { locale: "de-DE" },
  },
];

export const instagramCarouselCollections: InstagramCarouselCollection[] = [
  {
    name: "moers-festival-instagram-carousel",
    canvas: FestivalInstagramCarousel as React.ComponentType<AnyProps>,
    numberOfScreens: INSTAGRAM_CAROUSEL_SLIDE_NAMES.length,
    screenshotSize: {
      width: INSTAGRAM_CAROUSEL_WIDTH,
      height: INSTAGRAM_CAROUSEL_HEIGHT,
      orientation: "portrait",
    },
    schema: FestivalInstagramCarouselSchema as ZodType<AnyProps>,
    defaultProps: { locale: "de-DE" },
    slideNames: [...INSTAGRAM_CAROUSEL_SLIDE_NAMES],
  },
];

export const androidCollection: ScreenshotCollection = {
  name: "moers-festival-android",
  canvas: FestivalAndroid as React.ComponentType<AnyProps>,
  numberOfScreens: 4,
  screenshotSize: { width: 1080, height: 1920, orientation: "portrait" },
  schema: FestivalPromoSchema as ZodType<AnyProps>,
  defaultProps: { locale: "de-DE" },
};

export const cityCollections: ScreenshotCollection[] = [
  { name: "mein-moers-iphone", canvas: CityIPhone, screenshotSize: iPhone17Pro.portrait },
  { name: "mein-moers-android", canvas: CityAndroid, screenshotSize: androidCollection.screenshotSize },
].map((item) => ({
  ...item,
  numberOfScreens: cityDesigns.length,
  schema: z.object({ locale: z.literal("de-DE") }),
  defaultProps: { locale: "de-DE" },
}));

export const cityFastlaneCollections = cityDeviceKeys.map((device) => ({
  device,
  name: `mein-moers-serie-${device}`,
  canvas: (props: AnyProps) => <CitySeries {...props} device={device} />,
  screenshotSize: cityDevices[device].size,
  numberOfScreens: topicsForDevice(device).length,
  spacing: 0,
  schema: z.object({ locale: z.literal("de-DE"), palette: cityPaletteSchema }),
  defaultProps: { locale: "de-DE", palette: defaultCityPalette },
}));

export const citySeriesCollections = cityFastlaneCollections.filter(
  ({ device }) => device === "iphone" || device === "android",
);

// Pre-build stable Still components outside of render so they are not recreated on every render.
const collectionEntries = [...screenshotCollections, androidCollection, ...cityCollections, ...cityFastlaneCollections].map((c) => ({
  ...c,
  StillComponent: toStillComponent(
    c.canvas,
    c.screenshotSize,
    c.numberOfScreens,
    c.spacing ?? INTER_SCREENSHOT_SPACING,
  ),
}));

const instagramCarouselEntries = instagramCarouselCollections.map((c) => ({
  ...c,
  StillComponent: toStillComponent(
    c.canvas,
    c.screenshotSize,
    c.numberOfScreens,
    INTER_SCREENSHOT_SPACING,
  ),
}));

export const RemotionRoot: React.FC = () => {
  return (
    <>
      {collectionEntries.map((collection) => (
        <Still
          key={collection.name}
          id={collection.name}
          component={collection.StillComponent}
          schema={collection.schema}
          defaultProps={collection.defaultProps}
          width={
            collection.screenshotSize.width * collection.numberOfScreens +
            (collection.spacing ?? INTER_SCREENSHOT_SPACING) * (collection.numberOfScreens - 1)
          }
          height={collection.screenshotSize.height}
        />
      ))}
      {instagramCarouselEntries.map((collection) => (
        <Still
          key={collection.name}
          id={collection.name}
          component={collection.StillComponent}
          schema={collection.schema}
          defaultProps={collection.defaultProps}
          width={
            collection.screenshotSize.width * collection.numberOfScreens +
            INTER_SCREENSHOT_SPACING * (collection.numberOfScreens - 1)
          }
          height={collection.screenshotSize.height}
        />
      ))}
      <Still
        id="moers-festival-instagram-story-download"
        component={FestivalInstagramStoryDownload}
        width={INSTAGRAM_STORY_WIDTH}
        height={INSTAGRAM_STORY_HEIGHT}
      />
    </>
  );
};
