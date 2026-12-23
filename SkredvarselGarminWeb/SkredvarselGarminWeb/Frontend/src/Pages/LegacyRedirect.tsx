import { Navigate, useLocation } from "react-router";
import { type AppRouteKey, buildLocalizedPath } from "../paths";

// Old Norwegian paths that may still be linked to (routes.ts).
const targets: Record<string, AppRouteKey> = {
  "/minSide": "account",
  "/salgsbetingelser": "salesConditions",
  "/personvern": "privacy",
};

export default function LegacyRedirect() {
  const { pathname } = useLocation();

  return (
    <Navigate
      to={buildLocalizedPath("no", targets[pathname] ?? "home")}
      replace
    />
  );
}
