import type { citySeriesCopy } from "../i18n/translations";
import type { CityColors } from "./city-palettes";

const artwork = {
  home: (
    <>
      <path
        d="M-29 -27v-10h13v10h10v-10h12v10h10v-10h13v20l-7 6v39H8V11a8 8 0 0 0-16 0v17h-14v-39l-7-6Z"
        fill="currentColor"
      />
      <path
        stroke="currentColor"
        strokeWidth="7"
        strokeLinecap="round"
        d="M-29 31h58"
      />
    </>
  ),
  events: (
    <g transform="rotate(-18)">
      <path d="M-38 -24h76V-9a9 9 0 0 0 0 18v15h-76V9a9 9 0 0 0 0-18Z" />
      <path d="M12 -19v38" strokeDasharray="3 11" />
    </g>
  ),
  parking: <path d="M-15 30v-59H6a18 18 0 1 1 0 36h-21" strokeWidth="13" />,
  rubbish: (
    <>
      <path d="M-25 -18l4 49h42l4-49M-32 -19h64M-12 -20v-11h24v11M-8 -5V17M8 -5V17" />
    </>
  ),
  news: (
    <>
      <path d="M-32 19v-45h53v48a6 6 0 0 0 12 0V-9H21M-32 18q0 10 10 10h49M-18 -9H7M-18 9H5" />
    </>
  ),
  fuel: (
    <>
      <path d="M-32 30h43M-25 29v-58H5v58M-25 -5H5M6 4h6q5 0 5 6v6a8 8 0 0 0 16 0V-12L20 -26M32 -8h-8v-11" />
    </>
  ),
};

export const CityPin = ({
  topic,
  x,
  y,
  bright,
  colors,
  scale = 1,
}: {
  topic: keyof typeof citySeriesCopy;
  x: number;
  y: number;
  bright: boolean;
  scale?: number;
  colors: CityColors;
}) => {
  const id = "pin-" + topic;
  const body = bright ? colors.accent : colors.ink;
  const center = bright ? colors.ink : colors.accent;
  return (
    <svg
      width="202"
      height="261"
      viewBox="-101 -98 202 261"
      style={{
        position: "absolute",
        left: x - 101,
        top: y - 236,
        transformOrigin: "101px 236px",
        transform: `scale(${0.84 * scale})`,
        overflow: "visible",
      }}
    >
      <defs>
        <linearGradient id={id} x1="0" x2=".8" y1="0" y2="1">
          <stop stopColor={`color-mix(in srgb, ${body}, white 12%)`} />
          <stop offset="1" stopColor={body} />
        </linearGradient>
      </defs>
      <ellipse
        cx="0"
        cy="139"
        rx="43"
        ry="13"
        fill={colors.ink}
        opacity=".18"
        style={{ filter: "blur(6px)" }}
      />
      <path
        d="M-84 0a84 84 0 1 1 168 0C84 49 24 113 6 134Q0 141-6 134C-24 113-84 49-84 0Z"
        fill={`url(#${id})`}
        stroke="#fff"
        strokeOpacity=".47"
        strokeWidth="3"
        style={{ filter: "drop-shadow(0 9px 10px #10101a30)" }}
      />
      <circle r="59" fill={center} />
      <g
        color={body}
        stroke="currentColor"
        fill="none"
        strokeWidth="6.5"
        strokeLinejoin="round"
        strokeLinecap="round"
      >
        {artwork[topic]}
      </g>
    </svg>
  );
};
