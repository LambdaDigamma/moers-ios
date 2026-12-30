import { AbsoluteFill, Img, staticFile } from "remotion";

import type { CityColors } from "./city-palettes";

export const panelWidth = 1080;

// One north-up map in design coordinates. Only the southern crop varies by device.
// Source and projection are recorded in moers.svg. The dotted line is ornamental.
export const CityPanorama = ({
  height,
  colors,
}: {
  height: number;
  colors: CityColors;
}) => {
  const turn = height - 185;
  const edgeTrail = colors.dark === "sides" ? colors.accent : colors.ink;
  const centerTrail = colors.dark === "center" ? colors.accent : colors.ink;
  return (
    <AbsoluteFill
      style={{ background: colors.background, isolation: "isolate" }}
    >
      <svg width="100%" height={height} style={{ position: "absolute" }}>
        <defs>
          <linearGradient id="tide" x1="0%" y1="0%" x2="90%" y2="100%">
            <stop stopColor={colors.center[0]} />
            <stop offset=".48" stopColor={colors.center[1]} />
            <stop offset="1" stopColor={colors.center[2]} />
          </linearGradient>
        </defs>
        <path
          fill="url(#tide)"
          d={`M2070 -20 C2220 250 2195 460 2117 675
            S1780 1370 2070 ${height + 12}
            H4520 C4180 ${height - 420} 4300 ${height * 0.5} 4282 730
            Q4288 210 4140 -20Z`}
        />
      </svg>
      <Img
        src={staticFile("mein-moers/moers.svg")}
        style={{
          position: "absolute",
          width: "100%",
          opacity: colors.dark === "none" ? 0.62 : 0.73,
          filter: "blur(3px)",
          mixBlendMode: "soft-light",
          maskImage: "linear-gradient(#0006, #000 32%, #000 70%, #0009)",
        }}
      />
      <svg width="100%" height={height} style={{ position: "absolute" }}>
        <defs>
          <linearGradient
            id="trail"
            gradientUnits="userSpaceOnUse"
            x1="0"
            x2="6480"
          >
            <stop offset=".29" stopColor={edgeTrail} />
            <stop offset=".33" stopColor={centerTrail} />
            <stop offset=".65" stopColor={centerTrail} />
            <stop offset=".69" stopColor={edgeTrail} />
          </linearGradient>
        </defs>
        <path
          fill="none"
          stroke="url(#trail)"
          strokeWidth="11"
          strokeOpacity=".72"
          strokeLinecap="round"
          strokeDasharray="1 32"
          d={`M-12 865 C270 568 455 805 683 494 Q755 393 904 393
            C1020 390 1110 496 1233 351
            C1510 637 1560 1100 2010 960 S2585 1000 2720 636 Q2810 418 3071 426
            C3216 426 3240 462 3228 590
            C3200 810 2850 ${turn - 703} 3404 ${turn}
            C3620 ${turn + 153} 4180 ${turn + 152} 4302 ${turn + 24}
            C4440 ${turn - 125} 4312 ${turn - 172} 4510 ${turn - 473}
            S4930 829 5230 348
            C5335 390 5436 550 5580 405
            Q5900 510 6180 1080 T6670 1650`}
        />
      </svg>
    </AbsoluteFill>
  );
};
