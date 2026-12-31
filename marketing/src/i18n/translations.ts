export type Locale = "de-DE" | "en-US";

const translations = {
  "de-DE": {
    slot0_headline: "Dein persönlicher Begleiter fürs \nmoers festival!",
    slot1_headline: "Alle Acts im \nÜberblick",
    slot2_headline: "Alles Wichtige auf einen Blick",
    slot3_headline: "Finde jeden \nSpielort",
    download_headline: "Jetzt die App\nherunterladen",
  },
  "en-US": {
    slot0_headline: "Your personal companion for moers festival!",
    slot1_headline: "All acts at \na glance",
    slot2_headline: "Everything you \nneed to know",
    slot3_headline: "Find every \nvenue",
    download_headline: "Download\nthe app now",
  },
} as const;

type TranslationKey = keyof (typeof translations)["de-DE"];

export function t(locale: Locale, key: TranslationKey): string {
  return translations[locale][key];
}

export const cityHeadlines = {
  signal: "Moers auf\neinen Blick.",
  focus: "Was heute zählt.",
  home: "Hier bin ich\nzu Hause.",
  perspective: "Mein Moers.\nMein Tag.",
  map: "Deine Stadt.\nImmer dabei.",
} as const;

export const citySeriesCopy = {
  "de-DE": {
    home: "Mein Moers.\nImmer dabei.",
    events: "Was ist los\nin Moers?",
    parking: "Parkplätze\nim Blick.",
    rubbish: "Welche Tonne\nist dran?",
    news: "Was Moers\nbewegt.",
    fuel: "Spritpreise\nvergleichen.",
  },
  "en-US": {
    home: "Mein Moers.\nIn your pocket.",
    events: "What’s on\nin Moers?",
    parking: "Find a place\nto park.",
    rubbish: "Which bin\ngoes out?",
    news: "News from\nMoers.",
    fuel: "Compare\nfuel prices.",
  },
} as const;
