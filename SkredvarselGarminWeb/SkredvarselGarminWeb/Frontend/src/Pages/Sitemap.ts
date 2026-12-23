import { supportedLanguages } from "../i18n/resources";
import {
  type AppRouteKey,
  buildLocalizedPath,
  defaultLanguage,
  hreflangCodes,
  publicRouteKeys,
} from "../paths";
import { siteOrigin } from "../site";

// /sitemap.xml: the public pages in every language, with their language
// alternates. A resource route, prerendered at build time.

const url = (
  language: (typeof supportedLanguages)[number],
  routeKey: AppRouteKey,
) => `${siteOrigin}${buildLocalizedPath(language, routeKey)}`;

const alternates = (routeKey: AppRouteKey) =>
  [
    ...supportedLanguages.map(
      (language) =>
        `    <xhtml:link rel="alternate" hreflang="${hreflangCodes[language]}" href="${url(language, routeKey)}"/>`,
    ),
    `    <xhtml:link rel="alternate" hreflang="x-default" href="${url(defaultLanguage, routeKey)}"/>`,
  ].join("\n");

export const loader = () => {
  const entries = publicRouteKeys.flatMap((routeKey) =>
    supportedLanguages.map(
      (language) =>
        `  <url>\n    <loc>${url(language, routeKey)}</loc>\n${alternates(routeKey)}\n  </url>`,
    ),
  );

  return new Response(
    `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">
${entries.join("\n")}
</urlset>
`,
    { headers: { "Content-Type": "application/xml" } },
  );
};
