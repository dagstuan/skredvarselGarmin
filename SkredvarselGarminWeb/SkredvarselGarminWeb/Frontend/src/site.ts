import type { AppLanguage } from "./i18n/resources";
import { buildLocalizedPath } from "./paths";

// The site's canonical address. Canonical links, Open Graph URLs and the
// sitemap use it on every host.
export const siteOrigin = "https://skredvarsel.app";

// Umami, the self-hosted visitor statistics. The website ID is public; it is in
// the page's HTML. root.tsx loads the tracker.
export const umami = {
  scriptUrl: "https://stats.skredvarsel.app/script.js",
  websiteId: "80f65ebc-e05b-4126-88e6-86a54e643f16",
};

// The developer's other sites. They use the same language prefixes as this
// one, so the links open in the reader's language. Klokkekart has no Swedish
// and gets English instead.
export const getSisterSites = (language: AppLanguage) =>
  [
    {
      key: "klokkekart",
      name: "Klokkekart",
      host: "klokkekart.no",
      url: `https://klokkekart.no${buildLocalizedPath(language === "sv" ? "en" : language, "home")}`,
    },
    {
      key: "vaervarsel",
      name: "Værvarsel",
      host: "vaervarsel.app",
      url: `https://vaervarsel.app${buildLocalizedPath(language, "home")}`,
    },
  ] as const;
