import React from "react";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { t } from "../i18n/translations";
import type { FestivalPromoProps } from "./MoersFestivaliPhone17Pro";
import { Background, Headline, ScreenshotSlot } from "./FestivalSlide";

import { PixelFrame as Pixel } from "./PixelFrame";

export const FestivalAndroid: React.FC<FestivalPromoProps> = ({ locale }) => {
  const base = `festival-android/${locale}`;
  return (
    <AbsoluteFill className="bg-[#050505] overflow-hidden">
      <ScreenshotSlot index={0}>
        <Background />
        <Img
          src={staticFile("assets/logo.png")}
          className="absolute w-[42%] left-[29%] top-[60px]"
        />
        <Headline fontSize={88} className="px-[72px] top-[348px]">
          {t(locale, "slot0_headline")}
        </Headline>
        <Pixel src={`${base}/events.png`} width={912} top={704} angle={-2} />
      </ScreenshotSlot>
      <ScreenshotSlot index={1}>
        <Background />
        <Headline fontSize={94} className="text-center inset-x-0 top-[76px]">
          {t(locale, "slot1_headline")}
        </Headline>
        <Pixel
          src={`${base}/event_detail.png`}
          width={852}
          top={352}
          angle={2}
        />
      </ScreenshotSlot>
      <ScreenshotSlot index={2}>
        <Background />
        <Pixel src={`${base}/map.png`} width={790} top={-104} angle={-2} />
        <Headline fontSize={92} className="text-center inset-x-0 bottom-[78px]">
          {t(locale, "slot3_headline")}
        </Headline>
      </ScreenshotSlot>
      <ScreenshotSlot index={3}>
        <Background />
        <Img
          src={staticFile("assets/moon.png")}
          className="absolute opacity-40 blur-sm w-3/5 -right-24 top-16"
        />
        <Pixel src={`${base}/info.png`} width={704} top={68} angle={2} />
        <Headline
          fontSize={84}
          className="text-center inset-x-0 px-16 bottom-[76px]"
        >
          {t(locale, "slot2_headline")}
        </Headline>
      </ScreenshotSlot>
    </AbsoluteFill>
  );
};
