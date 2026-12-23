import type { MetaDescriptor, MetaFunction } from "react-router";
import { faqTopics } from "./Components/Faq/faqTopics";
import { i18nInstances } from "./i18n/index";
import { supportedLanguages, type AppLanguage } from "./i18n/resources";
import {
  type AppRouteKey,
  buildLocalizedPath,
  defaultLanguage,
  getLanguageFromPathname,
  hreflangCodes,
} from "./paths";
import { siteOrigin } from "./site";

const ogLocales: Record<AppLanguage, string> = {
  no: "nb_NO",
  en: "en_GB",
  sv: "sv_SE",
};

// 1200 × 630.
const ogImageUrl = `${siteOrigin}/og-image.jpg`;

// Pages for signed-in users and checkout, kept out of search results.
const noindexRoutes: ReadonlySet<AppRouteKey> = new Set([
  "account",
  "subscribe",
  "addWatch",
  "login",
  "admin",
]);

// The FAQ answers have tags for links and lists (Components/Faq/FaqAnswer.tsx).
const stripTags = (text: string) =>
  text
    .replace(/<\/(p|li)>/g, " ")
    .replace(/<[^>]*>/g, "")
    .replace(/\s+/g, " ")
    .trim();

// The title, meta tags, canonical and hreflang links for a route, and
// structured data for the front page and the FAQ, for a route module's
// `meta` export: `export const meta = routeMeta("faq")`. The links always use
// the canonical domain, also when the site is served from another host.
export const routeMeta =
  (routeKey: AppRouteKey): MetaFunction =>
  ({ location }) => {
    const language = getLanguageFromPathname(location.pathname);
    const { t } = i18nInstances[language];

    const title = t(($) => $.seo[routeKey].title);
    const description = t(($) => $.seo[routeKey].description);
    const urlFor = (lang: AppLanguage) =>
      `${siteOrigin}${buildLocalizedPath(lang, routeKey)}`;
    const canonicalUrl = urlFor(language);

    const tags: MetaDescriptor[] = [
      { title },
      { name: "description", content: description },
      ...(noindexRoutes.has(routeKey)
        ? [{ name: "robots", content: "noindex" }]
        : []),
      { property: "og:type", content: "website" },
      { property: "og:site_name", content: t(($) => $.nav.title) },
      { property: "og:image", content: ogImageUrl },
      { property: "og:image:width", content: "1200" },
      { property: "og:image:height", content: "630" },
      { property: "og:image:alt", content: description },
      { property: "og:title", content: title },
      { property: "og:description", content: description },
      { property: "og:url", content: canonicalUrl },
      { property: "og:locale", content: ogLocales[language] },
      { name: "twitter:card", content: "summary_large_image" },
      { name: "twitter:image", content: ogImageUrl },
      { name: "twitter:title", content: title },
      { name: "twitter:description", content: description },
      { tagName: "link", rel: "canonical", href: canonicalUrl },
      ...supportedLanguages.map((lang) => ({
        tagName: "link",
        rel: "alternate",
        hrefLang: hreflangCodes[lang],
        href: urlFor(lang),
      })),
      {
        tagName: "link",
        rel: "alternate",
        hrefLang: "x-default",
        href: urlFor(defaultLanguage),
      },
    ];

    if (routeKey === "home") {
      tags.push({
        "script:ld+json": {
          "@context": "https://schema.org",
          "@type": "SoftwareApplication",
          name: t(($) => $.nav.title),
          description,
          url: canonicalUrl,
          image: ogImageUrl,
          inLanguage: hreflangCodes[language],
          applicationCategory: "LifestyleApplication",
          operatingSystem: "Garmin Connect IQ",
          offers: {
            "@type": "Offer",
            price: "30",
            priceCurrency: "NOK",
            description: t(($) => $.frontPage.hero.note),
          },
        },
      });
    }

    if (routeKey === "faq") {
      tags.push({
        "script:ld+json": {
          "@context": "https://schema.org",
          "@type": "FAQPage",
          inLanguage: hreflangCodes[language],
          mainEntity: faqTopics.map((topic) => ({
            "@type": "Question",
            name: t(($) => $.faq.items[topic].question),
            acceptedAnswer: {
              "@type": "Answer",
              text: stripTags(t(($) => $.faq.items[topic].answer)),
            },
          })),
        },
      });
    }

    return tags;
  };
