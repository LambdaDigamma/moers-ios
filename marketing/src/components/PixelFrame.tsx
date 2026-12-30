import React from "react";
import { Img, staticFile } from "remotion";
// Inventas Pixel 11 Pro front render. Keep the native display under the bezel.
export const PixelFrame: React.FC<{
  src: string;
  width: number;
  top: number;
  angle: number;
  shadow?: string;
}> = ({ src, width, top, angle, shadow }) => (
  <div
    className="absolute left-1/2"
    style={{
      top,
      width,
      aspectRatio: "1426 / 2982",
      transform: `translateX(-50%) rotate(${angle}deg)`,
      filter: shadow ?? "drop-shadow(0 30px 60px rgba(0,0,0,0.65))",
    }}
  >
    <Img
      src={staticFile(src)}
      className="absolute"
      style={{
        left: `${(100 * 73) / 1426}%`,
        top: `${(100 * 63) / 2982}%`,
        width: `${(100 * 1280) / 1426}%`,
        borderRadius: `${(100 * 171.82) / 1280}% / ${(100 * 171.82) / 2856}%`,
      }}
    />
    <Img
      className="absolute inset-0 w-full"
      src={staticFile("frames/pixel-11-pro/obsidian-portrait.webp")}
    />
  </div>
);
