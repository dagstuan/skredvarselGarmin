import { startTransition, StrictMode } from "react";
import { hydrateRoot } from "react-dom/client";
import { HydratedRouter } from "react-router/dom";

// The browser's entry point. React Router finds this file by its name; it is the
// same as the default entry, plus the Facebook fix.

// Facebook's OAuth redirect adds "#_=_" to the URL.
if (window.location.hash === "#_=_") {
  history.replaceState(null, "", window.location.href.split("#")[0]);
}

startTransition(() => {
  hydrateRoot(
    document,
    <StrictMode>
      <HydratedRouter />
    </StrictMode>,
  );
});
