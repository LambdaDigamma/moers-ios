import React from "react";
import type {
  DeviceScreenshot,
  DeviceMultiScreenshot,
} from "../apple-screenshot-sizes";

export interface StillConfig {
  id: string;
  component: React.FC;
  width: number;
  height: number;
  defaultProps?: Record<string, unknown>;
}

export function deviceStill<Props extends object>({
  component,
  device,
  orientation = "portrait",
  defaultProps,
}: {
  component: React.ComponentType<Props>;
  device: DeviceScreenshot;
  orientation?: "portrait" | "landscape";
  defaultProps?: Props;
}): StillConfig {
  const size = orientation === "portrait" ? device.portrait : device.landscape;

  const StillComponent: React.FC = () => {
    return (
      <div
        style={{
          width: size.width,
          height: size.height,
          backgroundColor: "white",
        }}
      >
        {React.createElement(component, defaultProps)}
      </div>
    );
  };

  return {
    id: device.name.replace(/\s+/g, "-"),
    component: StillComponent,
    width: size.width,
    height: size.height,
    defaultProps: defaultProps as Record<string, unknown>,
  };
}

export function deviceStillAuto<Props extends object>({
  component,
  device,
  defaultProps,
}: {
  component: React.ComponentType<Props>;
  device: DeviceScreenshot;
  defaultProps?: Props;
}): StillConfig {
  return deviceStill({
    component,
    device,
    orientation: "portrait",
    defaultProps,
  });
}

export function deviceStillMulti<Props extends object>({
  component,
  device,
  sizeIndex = 0,
  defaultProps,
}: {
  component: React.ComponentType<Props>;
  device: DeviceMultiScreenshot;
  sizeIndex?: number;
  defaultProps?: Props;
}): StillConfig {
  const size = device.screenshotSizes[sizeIndex];
  if (!size) {
    throw new Error(
      `Invalid size index ${sizeIndex} for device ${device.name}`,
    );
  }

  const StillComponent: React.FC = () => {
    return (
      <div
        style={{
          width: size.width,
          height: size.height,
          backgroundColor: "white",
        }}
      >
        {React.createElement(component, defaultProps)}
      </div>
    );
  };

  return {
    id: `${device.name.replace(/\s+/g, "-")}-${sizeIndex}`,
    component: StillComponent,
    width: size.width,
    height: size.height,
    defaultProps: defaultProps as Record<string, unknown>,
  };
}

export function fixedStill<Props extends object>({
  component,
  width,
  height,
  defaultProps,
}: {
  component: React.ComponentType<Props>;
  width: number;
  height: number;
  defaultProps?: Props;
}): StillConfig {
  const StillComponent: React.FC = () => {
    return (
      <div style={{ width, height, backgroundColor: "white" }}>
        {React.createElement(component, defaultProps)}
      </div>
    );
  };

  return {
    id: component.displayName || component.name || "Unknown",
    component: StillComponent,
    width,
    height,
    defaultProps: defaultProps as Record<string, unknown>,
  };
}
