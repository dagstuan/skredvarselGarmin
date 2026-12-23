import type { Config } from "@react-router/dev/config";
import { supportedLanguages } from "./src/i18n/resources";
import { buildLocalizedPath, publicRouteKeys } from "./src/paths";

// React Router in framework mode, as a single-page app (no server rendering
// at runtime). The public pages and the sitemap are prerendered to static
// files at build time; every other path gets build/client/__spa-fallback.html,
// which the backend serves (Program.cs).
export default {
  appDirectory: "src",
  ssr: false,
  prerender: [
    ...supportedLanguages.flatMap((language) =>
      publicRouteKeys.map((routeKey) => buildLocalizedPath(language, routeKey)),
    ),
    "/sitemap.xml",
  ],
} satisfies Config;
