import { useEffect, useRef } from "react";
import { useLocation } from "react-router";
import { type AppRouteKey, useCurrentRouteKey } from "../paths";

// The modals open on top of the front page.
const frontPageRoutes: ReadonlySet<AppRouteKey> = new Set([
  "home",
  "account",
  "subscribe",
  "addWatch",
  "login",
]);

// Scrolls to the top on a new page, or to the #hash, but not when a modal
// opens or closes over the front page.
export const useScrollToTopOnNavigate = () => {
  const { pathname, hash } = useLocation();
  const routeKey = useCurrentRouteKey();
  const previousRouteKey = useRef(routeKey);

  useEffect(() => {
    const previous = previousRouteKey.current;
    previousRouteKey.current = routeKey;

    if (
      previous !== routeKey &&
      frontPageRoutes.has(previous) &&
      frontPageRoutes.has(routeKey)
    ) {
      return;
    }

    const target =
      document.getElementById(hash.slice(1)) ?? document.documentElement;
    target.scrollIntoView({ behavior: "instant" });
  }, [pathname, hash, routeKey]);
};
