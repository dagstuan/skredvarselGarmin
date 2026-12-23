import { route, type RouteConfig } from "@react-router/dev/routes";
import { supportedLanguages } from "./i18n/resources";
import { languagePrefixes, routeSegments } from "./paths";

// The route config for React Router's framework mode. Every language has the
// same routes under its prefix (paths.ts); a route module is shared by the
// languages, so each route gets an id with its language.

// Modals render on top of the front page, through its <Outlet />.
const modalRoutes = {
  account: "Pages/AccountPage.tsx",
  subscribe: "Pages/BuySubscriptionModalPage.tsx",
  addWatch: "Pages/AddWatchModalPage.tsx",
  login: "Pages/LoginModalPage.tsx",
} as const;

const pageRoutes = {
  faq: "Pages/FaqPage.tsx",
  salesConditions: "Pages/SalesConditionsPage.tsx",
  privacy: "Pages/PrivacyPolicyPage.tsx",
  admin: "Pages/AdminPage.tsx",
} as const;

const entries = <T extends object>(object: T) =>
  Object.entries(object) as [keyof T, string][];

export default [
  ...supportedLanguages.flatMap((language) => {
    const prefix = languagePrefixes[language];

    return [
      route(
        prefix || "/",
        "Pages/FrontPage.tsx",
        { id: `${language}-home` },
        entries(modalRoutes).map(([routeKey, file]) =>
          route(routeSegments[routeKey], file, {
            id: `${language}-${routeKey}`,
          }),
        ),
      ),
      ...entries(pageRoutes).map(([routeKey, file]) =>
        route(`${prefix}/${routeSegments[routeKey]}`, file, {
          id: `${language}-${routeKey}`,
        }),
      ),
    ];
  }),

  // Old Norwegian paths that may still be linked to.
  ...["minSide", "salgsbetingelser", "personvern"].map((path) =>
    route(path, "Pages/LegacyRedirect.tsx", { id: `legacy-${path}` }),
  ),

  route("sitemap.xml", "Pages/Sitemap.ts"),
  route("*", "Pages/NotFound.tsx"),
] satisfies RouteConfig;
