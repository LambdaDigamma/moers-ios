import type { Locale } from "../i18n/translations";

// Keep the German command-line defaults. Reject invalid locale flags before
// a device boots or any Fastlane file is replaced.
export function cityArguments(input: string[]) {
  const args: string[] = [];
  let locale: Locale | undefined;
  for (let i = 0; i < input.length; i++) {
    if (input[i] === "--locale" || input[i] === "-l") {
      if (locale) throw new Error("Specify --locale only once.");
      const value = input[++i];
      if (value !== "de-DE" && value !== "en-US") throw new Error("Choose --locale de-DE or en-US.");
      locale = value;
    } else {
      args.push(input[i]);
    }
  }
  return { args, locale: locale ?? ("de-DE" as const) };
}

export function cityArchiveName(name: string, locale: Locale) {
  return locale === "de-DE" ? name : `${name}-${locale}`;
}
