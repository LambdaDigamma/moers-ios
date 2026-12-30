import { Img, staticFile } from "remotion";
import { cityDevices, type CityAppleDevice } from "../city-devices";
import { cityFrames } from "../city-frames";

export const CityDeviceFrame = ({ device, src }: { device: CityAppleDevice; src: string }) => {
  const { file, width, height, radius } = cityFrames[device];
  const screen = cityDevices[device].size;
  const corner = `${100 * radius / width}cqw`;
  return (
    <div style={{ position: "relative", containerType: "inline-size", aspectRatio: `${width} / ${height}` }}>
      <Img
        src={staticFile(src)}
        style={{
          position: "absolute",
          left: `${50 * (1 - screen.width / width)}%`,
          top: `${50 * (1 - screen.height / height)}%`,
          width: `${100 * screen.width / width}%`,
          height: `${100 * screen.height / height}%`,
          objectFit: "cover",
          borderRadius: device === "duo-outer" ? `0 ${corner} ${corner} 0` : corner,
        }}
      />
      <Img
        src={staticFile(`frames/${file}`)}
        style={{ position: "absolute", inset: 0, width: "100%", height: "100%" }}
      />
    </div>
  );
};
