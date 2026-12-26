import { MonitorIcon, MoonIcon, SunIcon } from "lucide-react";
import { useTranslation } from "react-i18next";
import {
  setThemePreference,
  themePreferences,
  useThemePreference,
} from "../lib/theme";

const icons = { system: MonitorIcon, light: SunIcon, dark: MoonIcon };

// Made for the footer's dark background.
export const ThemeSwitcher = () => {
  const { t } = useTranslation();
  const current = useThemePreference();

  return (
    <fieldset>
      <legend className="sr-only">{t(($) => $.themeSwitcher.label)}</legend>
      <div className="flex w-fit gap-1 rounded-full p-1 ring-1 ring-white/15">
        {themePreferences.map((preference) => {
          const Icon = icons[preference];

          return (
            <label
              key={preference}
              className="flex cursor-pointer items-center gap-1.5 rounded-full px-3 py-1.5 text-sm font-semibold hover:text-white has-checked:bg-white/15 has-checked:text-white has-focus-visible:ring-4 has-focus-visible:ring-ring/40"
            >
              <input
                type="radio"
                name="theme"
                value={preference}
                checked={preference === current}
                onChange={() => setThemePreference(preference)}
                className="sr-only"
              />
              <Icon className="size-4" aria-hidden="true" />
              {t(($) => $.themeSwitcher[preference])}
            </label>
          );
        })}
      </div>
    </fieldset>
  );
};
