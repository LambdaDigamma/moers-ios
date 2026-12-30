import React from "react";
import { Img, staticFile } from "remotion";
import { clsx } from "clsx";
import { useScreenshotContext } from "./ScreenshotContext";

export const ScreenshotSlot: React.FC<{
  index: number;
  children?: React.ReactNode;
  className?: string;
}> = ({ index, children, className }) => {
  const { screenshotSize, spacing } = useScreenshotContext();

  return (
    <div
      style={{
        left: index * (screenshotSize.width + spacing),
        width: screenshotSize.width,
        height: screenshotSize.height,
      }}
      className={clsx("absolute top-0 overflow-visible", className)}
    >
      {children}
    </div>
  );
};

const NoiseOverlay: React.FC = () => (
  <svg className="absolute inset-0 w-full h-full opacity-[0.15] pointer-events-none">
    <filter id="noiseFilter">
      <feTurbulence
        type="fractalNoise"
        baseFrequency="0.65"
        numOctaves="3"
        stitchTiles="stitch"
      />
    </filter>
    <rect width="100%" height="100%" filter="url(#noiseFilter)" />
  </svg>
);

export const Background: React.FC = () => (
  <div className="absolute inset-0 overflow-hidden">
    <Img
      src={staticFile("assets/background.png")}
      className="absolute inset-0 object-cover w-full h-full blur-2xl scale-110 opacity-70"
    />
    <NoiseOverlay />
  </div>
);

export const Headline: React.FC<{
  children: React.ReactNode;
  style?: React.CSSProperties;
  className?: string;
  fontSize?: number;
}> = ({ children, style, className, fontSize = 96 }) => (
  <h1
    className={clsx(
      "font-typewriter leading-[1.1] font-bold text-white absolute tracking-tight drop-shadow-2xl whitespace-pre-line",
      className,
    )}
    style={{ fontSize, ...style }}
  >
    {children}
  </h1>
);
