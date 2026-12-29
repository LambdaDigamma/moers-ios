import React from "react";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { clsx } from "clsx";
import { IPhoneDuoFrame } from "./PhoneFrame";
import { useScreenshotContext } from "./ScreenshotContext";
import { loadFestivalFonts } from "../fonts";
import { t, type Locale } from "../i18n/translations";
import { type FestivalPromoProps } from "./MoersFestivaliPhone17Pro";

loadFestivalFonts();

// The raw captures come from the iPhone Duo simulator: the outer display while closed (portrait)
// and the inner display while open (wider than tall with the device upright). Positions are
// fractions of the slot size, as neither slot has the proportions of the iPhone or iPad canvases.
const rawDevice = "iPhone Duo";

const ScreenshotSlot: React.FC<{
  index: number;
  children?: React.ReactNode;
}> = ({ index, children }) => {
  const { screenshotSize, spacing } = useScreenshotContext();

  return (
    <div
      style={{
        left: index * (screenshotSize.width + spacing),
        width: screenshotSize.width,
        height: screenshotSize.height,
      }}
      className="absolute top-0 overflow-visible"
    >
      {children}
    </div>
  );
};

const NoiseOverlay: React.FC = () => (
  <svg className="absolute inset-0 w-full h-full opacity-[0.15] pointer-events-none">
    <filter id="noiseFilter-duo">
      <feTurbulence
        type="fractalNoise"
        baseFrequency="0.65"
        numOctaves="3"
        stitchTiles="stitch"
      />
    </filter>
    <rect width="100%" height="100%" filter="url(#noiseFilter-duo)" />
  </svg>
);

const Background: React.FC = () => (
  <div className="absolute inset-0 overflow-hidden">
    <Img
      src={staticFile("assets/background.png")}
      className="absolute inset-0 object-cover w-full h-full blur-2xl scale-110 opacity-70"
    />
    <NoiseOverlay />
  </div>
);

const Headline: React.FC<{
  children: React.ReactNode;
  style?: React.CSSProperties;
  className?: string;
  fontSize: number;
}> = ({ children, style, className, fontSize }) => (
  <h1
    className={clsx(
      "font-typewriter leading-[1.08] font-bold text-white absolute tracking-tight drop-shadow-2xl whitespace-pre-line text-center z-10",
      className,
    )}
    style={{
      fontSize,
      textShadow: "0 8px 28px rgba(0,0,0,0.72)",
      ...style,
    }}
  >
    {children}
  </h1>
);

const Logo: React.FC<{ top: number; width: string }> = ({ top, width }) => (
  <div className="absolute left-0 right-0 flex justify-center z-10" style={{ top }}>
    <Img
      src={staticFile("assets/logo.png")}
      style={{ width, filter: "drop-shadow(0 10px 30px rgba(0,0,0,0.5))" }}
    />
  </div>
);

const Moon: React.FC<{ top: number; width: string }> = ({ top, width }) => (
  <div className="absolute opacity-40 blur-sm" style={{ top, right: "-6%", width }}>
    <Img src={staticFile("assets/moon.png")} className="w-full h-auto" />
  </div>
);

const Device: React.FC<{
  src: string;
  width: number;
  top: number;
  left?: string;
  rotate: number;
}> = ({ src, width, top, left = "50%", rotate }) => {
  const { screenshotSize } = useScreenshotContext();

  return (
    <div
      className="absolute"
      style={{
        width,
        left,
        top,
        transform: `translateX(-50%) rotate(${rotate}deg)`,
        filter: "drop-shadow(0 30px 100px rgba(0,0,0,0.8))",
      }}
    >
      <IPhoneDuoFrame screen={screenshotSize}>
        <Img
          src={staticFile(src)}
          style={{ width: "100%", height: "100%", objectFit: "cover", display: "block" }}
        />
      </IPhoneDuoFrame>
    </div>
  );
};

/** The closed iPhone Duo: the phone layout on the outer display (1398 × 2034). */
export const MoersFestivaliPhoneDuoOuter: React.FC<FestivalPromoProps> = ({
  locale = "de-DE",
}) => {
  const { screenshotSize } = useScreenshotContext();
  const { width: w, height: h } = screenshotSize;
  const l = locale as Locale;
  const raw = (name: string) => `moers-festival/${locale}/${rawDevice}-outer-${name}.png`;

  return (
    <AbsoluteFill className="bg-[#050505] w-full h-full overflow-hidden">
      {/* ── Slot 0: Timetable — logo, headline, device rising from the bottom ── */}
      <ScreenshotSlot index={0}>
        <Background />
        <Logo top={h * 0.04} width="40%" />
        <Headline fontSize={w * 0.068} className="px-[6%]" style={{ top: h * 0.2, left: 0, right: 0 }}>
          {t(l, "slot0_headline")}
        </Headline>
        <Device src={raw("0-events")} width={w * 0.76} top={h * 0.44} left="52%" rotate={-2} />
      </ScreenshotSlot>

      {/* ── Slot 1: Event detail — headline on top ── */}
      <ScreenshotSlot index={1}>
        <Background />
        <Headline fontSize={w * 0.072} className="px-[5%]" style={{ top: h * 0.05, left: 0, right: 0 }}>
          {t(l, "slot1_headline")}
        </Headline>
        <Device src={raw("1-event_detail")} width={w * 0.72} top={h * 0.23} rotate={2} />
      </ScreenshotSlot>

      {/* ── Slot 2: Festival map — device from the top, headline at the bottom ── */}
      <ScreenshotSlot index={2}>
        <Background />
        <Device src={raw("3-map")} width={w * 0.74} top={-h * 0.05} rotate={-2} />
        <Headline fontSize={w * 0.072} className="px-[5%]" style={{ bottom: h * 0.08, left: 0, right: 0 }}>
          {t(l, "slot3_headline")}
        </Headline>
      </ScreenshotSlot>

      {/* ── Slot 3: Info & tickets — moon, device, headline at the bottom ── */}
      <ScreenshotSlot index={3}>
        <Background />
        <Moon top={h * 0.03} width="58%" />
        <Device src={raw("2-info")} width={w * 0.7} top={h * 0.06} left="44%" rotate={-2} />
        <Headline fontSize={w * 0.072} className="px-[7%]" style={{ bottom: h * 0.05, left: 0, right: 0 }}>
          {t(l, "slot2_headline")}
        </Headline>
      </ScreenshotSlot>
    </AbsoluteFill>
  );
};

/** The open iPhone Duo: the wide layout on the inner display (2853 × 2007). */
export const MoersFestivaliPhoneDuoInner: React.FC<FestivalPromoProps> = ({
  locale = "de-DE",
}) => {
  const { screenshotSize } = useScreenshotContext();
  const { width: w, height: h } = screenshotSize;
  const l = locale as Locale;
  const raw = (name: string) => `moers-festival/${locale}/${rawDevice}-inner-${name}.png`;

  return (
    <AbsoluteFill className="bg-[#050505] w-full h-full overflow-hidden">
      {/* ── Slot 0: Events beside their detail — logo on top, headline at the bottom ── */}
      <ScreenshotSlot index={0}>
        <Background />
        <Logo top={h * 0.025} width="17%" />
        <Device src={raw("0-events")} width={w * 0.66} top={h * 0.19} rotate={-1} />
        <Headline fontSize={w * 0.029} className="px-[8%]" style={{ bottom: h * 0.045, left: 0, right: 0 }}>
          {t(l, "slot0_headline")}
        </Headline>
      </ScreenshotSlot>

      {/* ── Slot 1: Festival map — headline at the bottom ── */}
      <ScreenshotSlot index={1}>
        <Background />
        <Device src={raw("1-map")} width={w * 0.78} top={h * 0.04} rotate={-1.5} />
        <Headline fontSize={w * 0.031} className="px-[9%]" style={{ bottom: h * 0.05, left: 0, right: 0 }}>
          {t(l, "slot3_headline")}
        </Headline>
      </ScreenshotSlot>

      {/* ── Slot 2: Info — moon, headline on top ── */}
      <ScreenshotSlot index={2}>
        <Background />
        <Moon top={h * 0.03} width="30%" />
        <Headline fontSize={w * 0.029} className="px-[8%]" style={{ top: h * 0.05, left: 0, right: 0 }}>
          {t(l, "slot2_headline")}
        </Headline>
        <Device src={raw("2-info")} width={w * 0.76} top={h * 0.17} rotate={1.25} />
      </ScreenshotSlot>
    </AbsoluteFill>
  );
};
