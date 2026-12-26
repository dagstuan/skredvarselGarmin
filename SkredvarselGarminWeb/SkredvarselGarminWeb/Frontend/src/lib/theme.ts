import { useSyncExternalStore } from "react";

// The color theme. It follows the system until the visitor picks one in the
// footer. The resolved theme is set as data-theme on <html>, which index.css
// uses for the dark tokens and Tailwind's dark: variant.

export const themePreferences = ["system", "light", "dark"] as const;

export type ThemePreference = (typeof themePreferences)[number];

const storageKey = "theme";
const darkQuery = "(prefers-color-scheme: dark)";

// Runs in <head>, before the first paint, so a dark page doesn't flash white.
// Must resolve the theme like applyTheme.
export const themeScript = `(function () {
  var theme;
  try { theme = localStorage.getItem("${storageKey}"); } catch (e) {}
  if (theme !== "light" && theme !== "dark") {
    theme = matchMedia("${darkQuery}").matches ? "dark" : "light";
  }
  document.documentElement.dataset.theme = theme;
})();`;

const readStoredPreference = (): ThemePreference => {
  try {
    const stored = localStorage.getItem(storageKey);
    return stored === "light" || stored === "dark" ? stored : "system";
  } catch {
    // Storage can be blocked in the browser.
    return "system";
  }
};

// Kept in memory too, so the choice works without storage.
let preference: ThemePreference | undefined;
const getPreference = () => (preference ??= readStoredPreference());

const listeners = new Set<() => void>();

const applyTheme = () => {
  const current = getPreference();
  const system = window.matchMedia(darkQuery).matches ? "dark" : "light";
  document.documentElement.dataset.theme =
    current === "system" ? system : current;
};

export const setThemePreference = (next: ThemePreference) => {
  preference = next;
  try {
    if (next === "system") {
      localStorage.removeItem(storageKey);
    } else {
      localStorage.setItem(storageKey, next);
    }
  } catch {
    // Without storage, the choice lasts until the page is reloaded.
  }
  applyTheme();
  listeners.forEach((listener) => listener());
};

// Follows changes to the system's theme, and to the choice in other tabs.
export const watchTheme = () => {
  const media = window.matchMedia(darkQuery);
  const onStorage = (event: StorageEvent) => {
    // The key is null when all of the storage is cleared.
    if (event.key === storageKey || event.key === null) {
      preference = readStoredPreference();
      applyTheme();
      listeners.forEach((listener) => listener());
    }
  };

  applyTheme();
  media.addEventListener("change", applyTheme);
  window.addEventListener("storage", onStorage);
  return () => {
    media.removeEventListener("change", applyTheme);
    window.removeEventListener("storage", onStorage);
  };
};

const subscribe = (listener: () => void) => {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
};

// "system" in the prerendered HTML, where the choice isn't known.
export const useThemePreference = () =>
  useSyncExternalStore<ThemePreference>(
    subscribe,
    getPreference,
    () => "system",
  );
