import "./index.css";
import { useEffect, type ReactNode } from "react";
import { Links, Meta, Outlet, Scripts, type MetaFunction } from "react-router";
import { QueryClientProvider } from "@tanstack/react-query";
import { ReactQueryDevtools } from "@tanstack/react-query-devtools";
import ErrorPage from "./Components/ErrorPage";
import { Footer } from "./Components/Footer";
import { LanguageProvider } from "./Components/LanguageProvider";
import { Nav } from "./Components/Nav";
import { Spinner } from "./Components/ui/spinner";
import { Toaster } from "./Components/ui/toast";
import { useScrollToTopOnNavigate } from "./hooks/useScrollToTopOnNavigate";
import { i18nInstances } from "./i18n/index";
import {
  getLanguageFromPathname,
  hreflangCodes,
  useCurrentLanguage,
} from "./paths";
import { themeScript, watchTheme } from "./lib/theme";
import { queryClient } from "./queryClient";
import { siteOrigin, umami } from "./site";

// The root route: the HTML document, the providers, and the nav and footer
// around every page. The route modules in Pages/ set their own title and meta
// tags (meta.ts).

export const Layout = ({ children }: { children: ReactNode }) => {
  const language = useCurrentLanguage();

  // Also sets the theme again if React has recreated <html>, which removes
  // the attribute the script below set.
  useEffect(watchTheme, []);

  return (
    // The app shell (__spa-fallback.html) is built for "/", so <html lang>
    // can differ from the URL's language; LanguageProvider sets it. The theme
    // script adds data-theme.
    <html lang={hreflangCodes[language]} suppressHydrationWarning>
      <head>
        <meta charSet="UTF-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <script dangerouslySetInnerHTML={{ __html: themeScript }} />
        <link rel="icon" type="image/svg+xml" href="/avalanche_icon.svg" />
        <Meta />
        <Links />
        {/* Counts page views, also on client-side navigation. Only on the real
            domain, and without the query string, which can hold a watch's code. */}
        <script
          defer
          src={umami.scriptUrl}
          data-website-id={umami.websiteId}
          data-domains={new URL(siteOrigin).hostname}
          data-exclude-search="true"
        />
      </head>
      <body>
        {children}
        <Scripts />
      </body>
    </html>
  );
};

const Providers = ({ children }: { children: ReactNode }) => (
  <QueryClientProvider client={queryClient}>
    <Toaster>
      <LanguageProvider>{children}</LanguageProvider>
      <ReactQueryDevtools initialIsOpen={false} />
    </Toaster>
  </QueryClientProvider>
);

export default function Root() {
  useScrollToTopOnNavigate();

  return (
    <Providers>
      <div className="flex min-h-screen flex-col">
        <Nav />
        <main className="w-full flex-1">
          <Outlet />
        </main>
        <Footer />
      </div>
    </Providers>
  );
}

// Shown by the app shell (__spa-fallback.html) until the page's code has
// loaded, on the pages that aren't prerendered. The shell is built once, so
// this must look the same in every language: no text.
export const HydrateFallback = () => (
  <div className="flex min-h-[40vh] items-center justify-center p-6">
    <Spinner className="size-6 text-muted-foreground" />
  </div>
);

// Unexpected errors, and unknown paths (Pages/NotFound.tsx), without the nav
// and footer.
export const ErrorBoundary = () => (
  <Providers>
    <ErrorPage />
  </Providers>
);

// For the error page; the pages set their own (meta.ts).
export const meta: MetaFunction = ({ location }) => [
  {
    title: i18nInstances[getLanguageFromPathname(location.pathname)].t(
      ($) => $.nav.title,
    ),
  },
  { name: "robots", content: "noindex" },
];
