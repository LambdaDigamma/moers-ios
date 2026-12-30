import { AbsoluteFill, Img, staticFile } from "remotion";
import { cityHeadlines } from "../i18n/translations";
import { IPhone17ProFrame } from "./PhoneFrame";
import { PixelFrame } from "./PixelFrame";
import { ScreenshotSlot } from "./FestivalSlide";
import { useScreenshotContext } from "./ScreenshotContext";

export const cityDesigns = Object.keys(
  cityHeadlines,
) as (keyof typeof cityHeadlines)[];
const ink = "#10162c";
const yellow = "#fff233";

const layouts = {
  signal: {
    background: yellow,
    color: ink,
    size: 177,
    top: 98,
    phone: 960,
    angle: -5,
    gap: 575,
  },
  focus: {
    background: "linear-gradient(165deg,#ffffff 30%,#e0e6f4)",
    color: ink,
    size: 113,
    top: 140,
    phone: 735,
    angle: 0,
    gap: 380,
  },
  home: {
    background: "linear-gradient(#ffb881,#ffe9ab 36%,#145950 55%)",
    color: "#103f40",
    size: 148,
    top: 80,
    phone: 785,
    angle: 0,
    gap: 670,
  },
  perspective: {
    background:
      "radial-gradient(ellipse at 90% 60%,#8268ff,#3232c6 56%,#101463)",
    color: "white",
    size: 157,
    top: 85,
    phone: 990,
    angle: 10,
    gap: 556,
  },
  map: {
    background: "#d9efd9",
    color: "#003c35",
    size: 142,
    top: 125,
    phone: 840,
    angle: 0,
    gap: 615,
  },
};

const Skyline = () => (
  <svg width="1080" height="1150" style={{ position: "absolute", top: 310 }}>
    <circle cx="550" cy="370" r="290" fill="#fff5c3" />
    <path
      fill="#ed9562"
      d="M0 400L95 330L180 400V330L245 270L310 335V440H700V350L810 265L925 350V410L1030 320L1080 365V1150H0Z"
    />
    <path
      fill="#b95439"
      d="M0 490H112V192L153 31L194 192V490H230V390L375 300L490 390V500H785V285L850 190L915 285V490H1080V1150H0Z"
    />
    <circle cx="153" cy="245" r="25" fill="#ffdf95" />
    <path
      stroke="#803525"
      strokeWidth="5"
      fill="none"
      d="M153 229V245L166 252"
    />
    {[0, 1, 2, 3, 4].map((n) => (
      <g key={n} transform={`translate(${n * 124} 0)`}>
        <path fill="#185d53" d="M0 530L62 456L124 530V1000H0Z" />
        <path stroke="#ffcd83" strokeWidth="19" d="M36 555v38m52-38v38" />
      </g>
    ))}
    <path fill="#145950" d="M0 700Q550 900 1080 550V1150H0Z" />
    {[10, 82, 953, 1040].map((x, i) => (
      <circle key={x} cx={x} cy={600 + (i % 2) * 100} r="92" fill="#21836d" />
    ))}
  </svg>
);

const StreetPattern = () => (
  <svg width="1080" height="2400" style={{ position: "absolute", top: 0 }}>
    <path fill="#ade0bd" d="M0 0H330L0 550ZM1080 480L580 1040L1080 1410Z" />
    <path
      stroke="#8bcfdf"
      strokeWidth="95"
      fill="none"
      d="M1000 -70Q640 280 933 650T792 1660T425 2500"
    />
    <g fill="none" stroke="white" strokeWidth="24" opacity=".8">
      <path d="M-50 30L1130 830M-70 1180L830 -70M-90 890L1200 140M0 1830L1060 2500M-30 1610L1080 900M-20 2400L1200 1280" />
      <path
        d="M-40 340L1090 1730M265 -40L1100 650M0 1370L1100 2070"
        strokeWidth="11"
      />
    </g>
    <path
      stroke="#017e65"
      strokeWidth="18"
      strokeDasharray="1 40"
      strokeLinecap="round"
      fill="none"
      d="M-20 1170 Q240 980 66 805T830 525Q939 500 970 297"
    />
    <path
      fill="#00765f"
      d="M970 314Q885 211 885 166a85 85 0 1 1 170 0Q1055 211 970 314"
    />
    <circle cx="970" cy="166" r="34" fill={yellow} />
  </svg>
);

const CityDashboard = ({ android }: { android: boolean }) => {
  const {
    screenshotSize: { width, height },
  } = useScreenshotContext();
  const scale = width / 1080;
  return (
    <AbsoluteFill>
      {cityDesigns.map((key, index) => {
        const { background, color, size, top, phone, angle, gap } =
          layouts[key];
        const centered = key === "focus" || key === "home";
        const phoneWidth =
          key === "focus"
            ? (height / scale - gap - 65) / (android ? 2.1 : 2.06)
            : android
              ? phone * 0.88
              : phone;
        return (
          <ScreenshotSlot index={index} key={key}>
            <AbsoluteFill style={{ overflow: "hidden", background }}>
              <div
                style={{
                  position: "absolute",
                  width: 1080,
                  height: height / scale,
                  transformOrigin: "top left",
                  transform: `scale(${scale})`,
                }}
              >
                {key === "home" && <Skyline />}
                {key === "map" && <StreetPattern />}
                {key === "perspective" &&
                  [0, 1, 2].map((n) => (
                    <div
                      key={n}
                      style={{
                        position: "absolute",
                        top: 480 + n * 114,
                        left: -520,
                        width: 2110,
                        height: 1320,
                        border: "5px solid #aeaaff77",
                        borderRadius: "50%",
                        transform: "rotate(-32deg)",
                      }}
                    />
                  ))}
                {key === "focus" && (
                  <div
                    style={{
                      position: "absolute",
                      top: 296,
                      left: 474,
                      width: 132,
                      height: 15,
                      borderRadius: 10,
                      background: yellow,
                    }}
                  />
                )}
                <div
                  style={{
                    position: "absolute",
                    top,
                    left: centered ? 0 : 68,
                    right: 0,
                    textAlign: centered ? "center" : "left",
                    fontFamily: "Arial, sans-serif",
                    fontWeight: 700,
                    fontSize: size,
                    lineHeight: 0.98,
                    letterSpacing: "-0.065em",
                    whiteSpace: "pre",
                    color,
                  }}
                >
                  {cityHeadlines[key].split("\n").map((line, i) => (
                    <div
                      key={line}
                      style={{
                        color: key === "perspective" && i ? yellow : color,
                      }}
                    >
                      {line}
                    </div>
                  ))}
                </div>
                <div
                  style={{
                    position: "absolute",
                    top: gap + (!android && angle !== 0 ? 85 : 0),
                    width: "100%",
                    transform:
                      key === "perspective"
                        ? "perspective(3400px) rotateY(-16deg)"
                        : "none",
                  }}
                >
                  {android ? (
                    <PixelFrame
                      src="mein-moers/android.png"
                      width={phoneWidth}
                      top={0}
                      angle={angle}
                    />
                  ) : (
                    <div
                      style={{
                        margin: "auto",
                        width: phoneWidth,
                        transform: `rotate(${angle}deg)`,
                        filter: "drop-shadow(0 32px 38px #09173240)",
                      }}
                    >
                      <IPhone17ProFrame>
                        <Img src={staticFile("mein-moers/iphone.png")} />
                      </IPhone17ProFrame>
                    </div>
                  )}
                </div>
              </div>
            </AbsoluteFill>
          </ScreenshotSlot>
        );
      })}
    </AbsoluteFill>
  );
};
export const CityIPhone = () => <CityDashboard android={false} />;
export const CityAndroid = () => <CityDashboard android />;
