import { z } from "zod";

export const cityPaletteSchema = z.enum([
  "stadtfarben",
  "kobalt",
  "koralle",
  "neutral",
]);
export type CityPalette = z.infer<typeof cityPaletteSchema>;
export const defaultCityPalette: CityPalette = "neutral";

export type CityColors = {
  background: string;
  center: [string, string, string];
  dark: "center" | "sides" | "none";
  ink: string;
  secondary: string;
  accent: string;
};

export const cityColors: Record<CityPalette, CityColors> = {
  stadtfarben: {
    background:
      "linear-gradient(112deg, #ffdb1c, #ffb700 29%, #ff980e 58%, #ffbb05 73%, #ffdc2c)",
    center: ["#29292d", "#101014", "#29282d"],
    dark: "center",
    ink: "#161519",
    secondary: "#362614",
    accent: "#ffd119",
  },
  kobalt: {
    background:
      "linear-gradient(111deg, #112fa9, #1956e5 27%, #20289e 57%, #1748d8 73%, #182991)",
    center: ["#ffdc2c", "#ffba08", "#ffd536"],
    dark: "sides",
    ink: "#0d2054",
    secondary: "#14337b",
    accent: "#ffdf36",
  },
  koralle: {
    background:
      "linear-gradient(118deg, #ff896a, #ff554a 26%, #ff593d 52%, #ff685b 72%, #ff9863)",
    center: ["#223067", "#0a183d", "#203775"],
    dark: "center",
    ink: "#0d173a",
    secondary: "#352044",
    accent: "#ff9676",
  },
  neutral: {
    background:
      "linear-gradient(118deg, #f8f7f3, #deddd9 28%, #cac9c6 56%, #e8e7e2 76%, #f7f6f2)",
    center: ["#c2c3c6", "#d4d5d7", "#bcbec2"],
    dark: "none",
    ink: "#18191e",
    secondary: "#45474f",
    accent: "#faf9f5",
  },
};
