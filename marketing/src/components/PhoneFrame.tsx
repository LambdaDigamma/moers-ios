import React from "react";
import { Img, staticFile } from "remotion";

export type Orientation = "portrait" | "landscape";

// =============================================================================
// Image loader abstraction for Storybook/Remotion compatibility
// =============================================================================

type FrameImageProps = { src: string; style?: React.CSSProperties };
// Storybook serves frame assets directly. The Remotion root installs its render-aware loader.
let ImageComponent: React.ComponentType<FrameImageProps> | "img" = "img";

let pathTransformer: (path: string) => string = (path) => path;

export function setImageLoader(
  loader: React.ComponentType<FrameImageProps>,
  transformer?: (path: string) => string,
) {
  ImageComponent = loader;
  if (transformer) {
    pathTransformer = transformer;
  }
}

export function setRemotionImageLoader() {
  setImageLoader(Img, staticFile);
}

// iPhone 17 Pro colors
export type IPhone17ProColor = "Silver" | "Deep Blue" | "Cosmic Orange";

// iPhone 17 Pro Max colors
export type IPhone17ProMaxColor = "Silver" | "Deep Blue" | "Cosmic Orange";

// iPhone 17 colors
export type IPhone17Color =
  | "Black"
  | "White"
  | "Lavender"
  | "Mist Blue"
  | "Sage";

// iPhone 16 Pro colors
export type IPhone16ProColor =
  | "Black Titanium"
  | "White Titanium"
  | "Natural Titanium"
  | "Desert Titanium";

// iPhone 16 Pro Max colors
export type IPhone16ProMaxColor =
  | "Black Titanium"
  | "White Titanium"
  | "Natural Titanium"
  | "Desert Titanium";

// iPhone 16 colors
export type IPhone16Color = "Black" | "White" | "Pink" | "Teal" | "Ultramarine";

// iPhone Air colors
export type IPhoneAirColor =
  | "Space Black"
  | "Cloud White"
  | "Sky Blue"
  | "Light Gold";

// iPad Pro 13" M4 colors
export type IPadPro13M4Color = "Space Gray" | "Silver";

// iPad Pro 11" M4 colors
export type IPadPro11M4Color = "Space Gray" | "Silver";

// iPad Air 11" M2 colors
export type IPadAir11M2Color =
  | "Space Gray"
  | "Silver"
  | "Blue"
  | "Purple"
  | "Stardust";

// iPad mini colors
export type IPadMiniColor = "Starlight";

// iPad colors
export type IPadColor = "Silver";

// =============================================================================
// Frame definitions with screen area percentages
// =============================================================================

interface FrameDefinition {
  folder: string;
  screenArea: {
    portrait: {
      top: string;
      left: string;
      right: string;
      bottom: string;
      borderRadius: string;
    };
    landscape: {
      top: string;
      left: string;
      right: string;
      bottom: string;
      borderRadius: string;
    };
  };
}

const frameDefinitions: Record<string, FrameDefinition> = {
  "iPhone 17 Pro": {
    folder: "iPhone 17 Pro",
    screenArea: {
      portrait: {
        top: "2%",
        left: "5%",
        right: "5%",
        bottom: "2.5%",
        borderRadius: "8%",
      },
      landscape: {
        top: "5%",
        left: "2%",
        right: "2%",
        bottom: "5%",
        borderRadius: "8%",
      },
    },
  },
  "iPhone 17 Pro Max": {
    folder: "iPhone 17 Pro Max",
    screenArea: {
      portrait: {
        top: "2.2%",
        left: "5.1%",
        right: "5.1%",
        bottom: "2.2%",
        borderRadius: "7%",
      },
      landscape: {
        top: "5.1%",
        left: "2.2%",
        right: "2.2%",
        bottom: "5.1%",
        borderRadius: "7%",
      },
    },
  },
  "iPhone 17": {
    folder: "iPhone 17",
    screenArea: {
      portrait: {
        top: "2.5%",
        left: "5.3%",
        right: "5.3%",
        bottom: "2.5%",
        borderRadius: "8%",
      },
      landscape: {
        top: "5.9%",
        left: "2.5%",
        right: "2.6%",
        bottom: "5.7%",
        borderRadius: "8%",
      },
    },
  },
  "iPhone 16 Pro": {
    folder: "iPhone 16 Pro",
    screenArea: {
      portrait: {
        top: "2.5%",
        left: "5.3%",
        right: "5.3%",
        bottom: "2.5%",
        borderRadius: "8%",
      },
      landscape: {
        top: "5.2%",
        left: "2.4%",
        right: "2.4%",
        bottom: "5.2%",
        borderRadius: "8%",
      },
    },
  },
  "iPhone 16 Pro Max": {
    folder: "iPhone 16 Pro Max",
    screenArea: {
      portrait: {
        top: "2.2%",
        left: "5.0%",
        right: "5.0%",
        bottom: "2.2%",
        borderRadius: "7%",
      },
      landscape: {
        top: "5.1%",
        left: "2.2%",
        right: "2.2%",
        bottom: "5.1%",
        borderRadius: "8%",
      },
    },
  },
  "iPhone 16": {
    folder: "iPhone 16",
    screenArea: {
      portrait: {
        top: "3.2%",
        left: "6.6%",
        right: "6.6%",
        bottom: "3.2%",
        borderRadius: "7%",
      },
      landscape: {
        top: "6.6%",
        left: "3.2%",
        right: "3.2%",
        bottom: "6.6%",
        borderRadius: "7%",
      },
    },
  },
  "iPhone 16 Plus": {
    folder: "iPhone 16 Plus",
    screenArea: {
      portrait: {
        top: "2.9%",
        left: "6.1%",
        right: "6.1%",
        bottom: "2.9%",
        borderRadius: "7%",
      },
      landscape: {
        top: "6.1%",
        left: "2.9%",
        right: "2.9%",
        bottom: "6.1%",
        borderRadius: "7%",
      },
    },
  },
  "iPhone Air": {
    folder: "iPhone Air",
    screenArea: {
      portrait: {
        top: "2.5%",
        left: "4.3%",
        right: "4.3%",
        bottom: "2.5%",
        borderRadius: "8%",
      },
      landscape: {
        top: "4.5%",
        left: "2.5%",
        right: "2.5%",
        bottom: "4.3%",
        borderRadius: "8%",
      },
    },
  },
  "iPad Pro 13 - M4": {
    folder: "iPad Pro 13 - M4",
    screenArea: {
      portrait: {
        top: "4.1%",
        left: "5.1%",
        right: "5.1%",
        bottom: "4.1%",
        borderRadius: "2.3%",
      },
      landscape: {
        top: "5.1%",
        left: "4.1%",
        right: "4.1%",
        bottom: "5.1%",
        borderRadius: "2.3%",
      },
    },
  },
  "iPad Pro 11 - M4": {
    folder: "iPad Pro 11 - M4",
    screenArea: {
      portrait: {
        top: "4.1%",
        left: "5.6%",
        right: "5.6%",
        bottom: "4.1%",
        borderRadius: "2.3%",
      },
      landscape: {
        top: "5.5%",
        left: "4.1%",
        right: "4.1%",
        bottom: "5.6%",
        borderRadius: "2.3%",
      },
    },
  },
  'iPad Air 11" - M2': {
    folder: 'iPad Air 11" - M2',
    screenArea: {
      portrait: {
        top: "4.9%",
        left: "6.8%",
        right: "6.8%",
        bottom: "4.9%",
        borderRadius: "1.8%",
      },
      landscape: {
        top: "6.8%",
        left: "4.9%",
        right: "4.9%",
        bottom: "6.8%",
        borderRadius: "1.8%",
      },
    },
  },
  "iPad mini": {
    folder: "iPad mini",
    screenArea: {
      portrait: {
        top: "5.5%",
        left: "8.2%",
        right: "8.2%",
        bottom: "5.5%",
        borderRadius: "2.2%",
      },
      landscape: {
        top: "8.2%",
        left: "5.5%",
        right: "5.5%",
        bottom: "8.2%",
        borderRadius: "2.2%",
      },
    },
  },
  iPad: {
    folder: "iPad",
    screenArea: {
      portrait: {
        top: "9.4%",
        left: "5.9%",
        right: "5.9%",
        bottom: "9.4%",
        borderRadius: "0px",
      },
      landscape: {
        top: "5.9%",
        left: "9.4%",
        right: "9.4%",
        bottom: "5.9%",
        borderRadius: "0px",
      },
    },
  },
};

function getFrameImagePath(
  device: string,
  orientation: Orientation,
  color?: string,
): string {
  const frameDef = frameDefinitions[device];
  if (!frameDef) {
    throw new Error(`Unknown device: ${device}`);
  }

  const deviceName = frameDef.folder;

  if (color) {
    return `${frameDef.folder}/${deviceName} - ${color} - ${orientation.charAt(0).toUpperCase() + orientation.slice(1)}.png`;
  }

  // Try to find a default
  return `${frameDef.folder}/${deviceName} - ${orientation.charAt(0).toUpperCase() + orientation.slice(1)}.png`;
}

// =============================================================================
// Generic PhoneFrame component
// =============================================================================

type PhoneFrameProps = {
  children: React.ReactNode;
  device: string;
  orientation?: Orientation;
  color?: string;
};

export const PhoneFrame: React.FC<PhoneFrameProps> = ({
  children,
  device,
  orientation = "portrait",
  color,
}) => {
  const frameDef = frameDefinitions[device];

  if (!frameDef) {
    // Fallback to generic frame if device not found
    return (
      <div
        style={{
          position: "relative",
          width: "100%",
          height: "100%",
          backgroundColor: "#1a1a1a",
          borderRadius: "40px",
          padding: "15px",
          boxShadow: "0 20px 60px rgba(0,0,0,0.5)",
        }}
      >
        <div
          style={{
            position: "relative",
            borderRadius: "40px",
            overflow: "hidden",
            backgroundColor: "white",
          }}
        >
          {children}
        </div>
      </div>
    );
  }

  try {
    const framePath = getFrameImagePath(device, orientation, color);
    const staticFilePath = pathTransformer(`frames/${framePath}`);

    return (
      <div style={{ position: "relative", width: "100%", height: "100%" }}>
        <ImageComponent
          style={{
            position: "relative",
            zIndex: 10,
            width: "100%",
            height: "100%",
            display: "block",
          }}
          src={staticFilePath}
        />
        <div
          style={{
            position: "absolute",
            top: frameDef.screenArea[orientation].top,
            left: frameDef.screenArea[orientation].left,
            right: frameDef.screenArea[orientation].right,
            bottom: frameDef.screenArea[orientation].bottom,
            zIndex: 0,
            overflow: "hidden",
            borderRadius: frameDef.screenArea[orientation].borderRadius,
            backgroundColor: "white",
          }}
        >
          {children}
        </div>
      </div>
    );
  } catch {
    // Fallback if frame image not found
    return (
      <div
        style={{
          position: "relative",
          maxWidth: "100%",
          height: "auto",
          backgroundColor: "#1a1a1a",
          borderRadius: "40px",
          padding: "15px",
          boxShadow: "0 20px 60px rgba(0,0,0,0.5)",
        }}
      >
        <div
          style={{
            position: "relative",
            borderRadius: "40px",
            overflow: "hidden",
            backgroundColor: "white",
          }}
        >
          {children}
        </div>
      </div>
    );
  }
};

// =============================================================================
// Typed device-specific components
// =============================================================================

// iPhone 17 Pro
type IPhone17ProFrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPhone17ProColor;
};

export const IPhone17ProFrame: React.FC<IPhone17ProFrameProps> = ({
  children,
  orientation = "portrait",
  color = "Silver",
}) => (
  <PhoneFrame device="iPhone 17 Pro" orientation={orientation} color={color}>
    {children}
  </PhoneFrame>
);

// iPhone 17 Pro Max
type IPhone17ProMaxFrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPhone17ProMaxColor;
};

export const IPhone17ProMaxFrame: React.FC<IPhone17ProMaxFrameProps> = ({
  children,
  orientation = "portrait",
  color = "Silver",
}) => (
  <PhoneFrame
    device="iPhone 17 Pro Max"
    orientation={orientation}
    color={color}
  >
    {children}
  </PhoneFrame>
);

// iPhone 17
type IPhone17FrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPhone17Color;
};

export const IPhone17Frame: React.FC<IPhone17FrameProps> = ({
  children,
  orientation = "portrait",
  color = "Black",
}) => (
  <PhoneFrame device="iPhone 17" orientation={orientation} color={color}>
    {children}
  </PhoneFrame>
);

// iPhone 16 Pro
type IPhone16ProFrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPhone16ProColor;
};

export const IPhone16ProFrame: React.FC<IPhone16ProFrameProps> = ({
  children,
  orientation = "portrait",
  color = "Black Titanium",
}) => (
  <PhoneFrame device="iPhone 16 Pro" orientation={orientation} color={color}>
    {children}
  </PhoneFrame>
);

// iPhone 16 Pro Max
type IPhone16ProMaxFrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPhone16ProMaxColor;
};

export const IPhone16ProMaxFrame: React.FC<IPhone16ProMaxFrameProps> = ({
  children,
  orientation = "portrait",
  color = "Black Titanium",
}) => (
  <PhoneFrame
    device="iPhone 16 Pro Max"
    orientation={orientation}
    color={color}
  >
    {children}
  </PhoneFrame>
);

// iPhone 16
type IPhone16FrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPhone16Color;
};

export const IPhone16Frame: React.FC<IPhone16FrameProps> = ({
  children,
  orientation = "portrait",
  color = "Black",
}) => (
  <PhoneFrame device="iPhone 16" orientation={orientation} color={color}>
    {children}
  </PhoneFrame>
);

// iPhone 16 Plus
type IPhone16PlusFrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPhone16Color;
};

export const IPhone16PlusFrame: React.FC<IPhone16PlusFrameProps> = ({
  children,
  orientation = "portrait",
  color = "Black",
}) => (
  <PhoneFrame device="iPhone 16 Plus" orientation={orientation} color={color}>
    {children}
  </PhoneFrame>
);

// iPhone Air
type IPhoneAirFrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPhoneAirColor;
};

export const IPhoneAirFrame: React.FC<IPhoneAirFrameProps> = ({
  children,
  orientation = "portrait",
  color = "Space Black",
}) => (
  <PhoneFrame device="iPhone Air" orientation={orientation} color={color}>
    {children}
  </PhoneFrame>
);

// iPad Pro 13" M4
type IPadPro13M4FrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPadPro13M4Color;
};

export const IPadPro13M4Frame: React.FC<IPadPro13M4FrameProps> = ({
  children,
  orientation = "portrait",
  color = "Space Gray",
}) => (
  <PhoneFrame
    device="iPad Pro 13 - M4"
    orientation={orientation}
    color={color}
  >
    {children}
  </PhoneFrame>
);

// iPad Pro 11" M4
type IPadPro11M4FrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPadPro11M4Color;
};

export const IPadPro11M4Frame: React.FC<IPadPro11M4FrameProps> = ({
  children,
  orientation = "portrait",
  color = "Space Gray",
}) => (
  <PhoneFrame
    device="iPad Pro 11 - M4"
    orientation={orientation}
    color={color}
  >
    {children}
  </PhoneFrame>
);

// iPad Air 11" M2
type IPadAir11M2FrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPadAir11M2Color;
};

export const IPadAir11M2Frame: React.FC<IPadAir11M2FrameProps> = ({
  children,
  orientation = "portrait",
  color = "Space Gray",
}) => (
  <PhoneFrame
    device='iPad Air 11" - M2'
    orientation={orientation}
    color={color}
  >
    {children}
  </PhoneFrame>
);

// iPad mini
type IPadMiniFrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPadMiniColor;
};

export const IPadMiniFrame: React.FC<IPadMiniFrameProps> = ({
  children,
  orientation = "portrait",
  color = "Starlight",
}) => (
  <PhoneFrame device="iPad mini" orientation={orientation} color={color}>
    {children}
  </PhoneFrame>
);

// iPad
type IPadFrameProps = {
  children: React.ReactNode;
  orientation?: Orientation;
  color?: IPadColor;
};

export const IPadFrame: React.FC<IPadFrameProps> = ({
  children,
  orientation = "portrait",
  color = "Silver",
}) => (
  <PhoneFrame device="iPad" orientation={orientation} color={color}>
    {children}
  </PhoneFrame>
);

// iPhone Duo
// There is no iPhone Duo artwork in frames/, so the bezel is drawn. The screen takes the
// display's aspect ratio, so a capture of that display fills it without being cropped.
type IPhoneDuoFrameProps = {
  children: React.ReactNode;
  screen: { width: number; height: number };
};

export const IPhoneDuoFrame: React.FC<IPhoneDuoFrameProps> = ({
  children,
  screen,
}) => (
  <div style={{ containerType: "inline-size", width: "100%" }}>
    <div
      style={{
        padding: "2.4cqw",
        borderRadius: "9cqw",
        background:
          "linear-gradient(145deg, #4a4a4e 0%, #1c1c1e 42%, #2e2e31 100%)",
        boxShadow:
          "inset 0 0 0 0.3cqw rgba(255,255,255,0.22), inset 0 0 0 1.1cqw #0a0a0b",
      }}
    >
      <div
        style={{
          aspectRatio: `${screen.width} / ${screen.height}`,
          borderRadius: "6.8cqw",
          overflow: "hidden",
          backgroundColor: "black",
        }}
      >
        {children}
      </div>
    </div>
  </div>
);
