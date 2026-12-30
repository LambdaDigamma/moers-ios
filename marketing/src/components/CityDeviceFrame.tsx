import { Img, staticFile } from "remotion";
import { cityDevices, type CityDevice } from "../city-devices";
import {
  IPadPro11M4Frame,
  IPadPro13M4Frame,
  IPhone17ProFrame,
  IPhone17ProMaxFrame,
  IPhoneDuoFrame,
} from "./PhoneFrame";

// The older phones have no frame artwork in the project. Leave the image at
// its native aspect ratio and build the bezel around it, including Touch ID.
export const CityDeviceFrame = ({ device, src }: { device: CityDevice; src: string }) => {
  const capture = <Img src={staticFile(src)} style={{ width: "100%", display: "block" }} />;
  switch (device) {
    case "iphone": return <IPhone17ProFrame>{capture}</IPhone17ProFrame>;
    case "iphone-17-pro-max": return <IPhone17ProMaxFrame>{capture}</IPhone17ProMaxFrame>;
    case "ipad-11": return <IPadPro11M4Frame>{capture}</IPadPro11M4Frame>;
    case "ipad-13": return <IPadPro13M4Frame>{capture}</IPadPro13M4Frame>;
    case "duo-outer":
    case "duo-inner":
      return <IPhoneDuoFrame screen={cityDevices[device].size}>{capture}</IPhoneDuoFrame>;
    case "android": throw new Error("Use the Pixel frame for Android.");
  }

  const se = device === "iphone-se";
  const inset = se ? 6.7 : device === "iphone-12" ? 5.7 : 5.1;
  return (
    <div style={{ containerType: "inline-size" }}>
      <div style={{
        position: "relative",
        padding: se ? `25.6cqw ${inset}cqw` : `${inset}cqw`,
        borderRadius: se ? "14.2cqw" : "15.8cqw",
        background: "linear-gradient(130deg,#25262a,#080809 26%,#111114 86%,#242529)",
        boxShadow: "inset 0 0 0 .45cqw #54545a, inset 0 0 0 .85cqw #acadb0, inset 0 0 0 1.45cqw #393a3e, inset 0 0 0 1.85cqw #000",
      }}>
        <div style={{ overflow: "hidden", borderRadius: se ? 0 : "10.5cqw" }}>
          {capture}
        </div>
        {se ? (
          <div style={{
            position: "absolute", bottom: "4.25cqw", left: "41.5cqw", width: "17cqw", height: "17cqw",
            borderRadius: "50%", background: "linear-gradient(125deg,#222327,#797a7f,#050506,#58595a)",
            padding: ".8cqw",
          }}>
            <div style={{ width: "100%", height: "100%", borderRadius: "50%", background: "#0d0e10" }} />
          </div>
        ) : (
          <div style={{
            position: "absolute", top: `${inset - 1}cqw`, left: "26.5cqw", width: "47cqw", height: "7.9cqw",
            background: "#101113", borderRadius: "0 0 4cqw 4cqw",
          }} />
        )}
        <div style={{
          position: "absolute", top: se ? "12.3cqw" : "7.5cqw", left: "43cqw",
          width: "14cqw", height: "1.5cqw", borderRadius: "1cqw", background: "#34353a",
          boxShadow: "inset 0 .35cqw .38cqw #000",
        }} />
        <div style={{
          position: "absolute", top: se ? "11.3cqw" : "6.6cqw", left: se ? "33cqw" : "61cqw",
          width: "3.2cqw", height: "3.2cqw", borderRadius: "50%",
          background: "radial-gradient(circle at 54% 40%,#293348,#10131c 45%,#050506 65%)",
        }} />
      </div>
    </div>
  );
};
