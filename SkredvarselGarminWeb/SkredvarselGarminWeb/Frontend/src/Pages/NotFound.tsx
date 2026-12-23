import { data } from "react-router";

// Every path no other route matches. The 404 is thrown from a clientLoader
// rather than left to the router: the app shell (__spa-fallback.html) holds
// the loading state, so the page hydrates with that first and then shows the
// root ErrorBoundary.
export const clientLoader = () => {
  throw data(null, { status: 404 });
};

export default function NotFound() {
  return null;
}
