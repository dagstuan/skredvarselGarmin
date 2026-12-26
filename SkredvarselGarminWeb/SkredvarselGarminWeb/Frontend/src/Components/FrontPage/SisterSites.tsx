import { ArrowUpRightIcon, CloudSunIcon, MapIcon } from "lucide-react";
import { useTranslation } from "react-i18next";
import { useCurrentLanguage } from "../../paths";
import { getSisterSites } from "../../site";

const icons = { klokkekart: MapIcon, vaervarsel: CloudSunIcon };

// The developer's other sites for Garmin watches.
export const SisterSites = () => {
  const { t } = useTranslation();
  const language = useCurrentLanguage();

  return (
    <section>
      <div className="mx-auto w-full max-w-6xl px-4 py-16 sm:px-6 sm:py-24">
        <h2 className="text-3xl font-extrabold tracking-tight sm:text-4xl">
          {t(($) => $.frontPage.sisterSites.title)}
        </h2>
        <p className="mt-4 text-lg text-foreground/80">
          {t(($) => $.frontPage.sisterSites.text)}
        </p>
        <ul className="mt-10 grid gap-6 md:grid-cols-2">
          {getSisterSites(language).map(({ key, name, host, url }) => {
            const Icon = icons[key];

            return (
              <li key={key}>
                <a
                  href={url}
                  className="group flex h-full gap-5 rounded-3xl bg-card p-6 ring-1 ring-border transition hover:shadow-lg hover:ring-night-900/20 dark:hover:ring-white/20 focus-visible:ring-4 focus-visible:ring-ring/40 focus-visible:outline-none sm:p-8"
                >
                  <span className="flex size-14 shrink-0 items-center justify-center rounded-2xl bg-night-900 text-sun-400 dark:bg-night-700">
                    <Icon className="size-7" aria-hidden="true" />
                  </span>
                  <span className="flex flex-col gap-2">
                    <span className="text-2xl font-extrabold tracking-tight">
                      {name}
                    </span>
                    <span className="text-muted-foreground">
                      {t(($) => $.frontPage.sisterSites[key])}
                    </span>
                    <span className="mt-auto inline-flex items-center gap-1.5 pt-2 font-semibold text-link group-hover:underline">
                      {host}
                      <ArrowUpRightIcon className="size-4" aria-hidden="true" />
                    </span>
                  </span>
                </a>
              </li>
            );
          })}
        </ul>
      </div>
    </section>
  );
};
