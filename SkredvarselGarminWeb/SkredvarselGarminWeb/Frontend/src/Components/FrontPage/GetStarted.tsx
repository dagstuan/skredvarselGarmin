import { CheckIcon } from "lucide-react";
import { useTranslation } from "react-i18next";
import { BuyButton } from "../BuyButton";
import { CiqStoreButton } from "../CiqStoreButton";

// How to get the app onto the watch, next to what it costs.
export const GetStarted = () => {
  const { t } = useTranslation();

  return (
    <section className="mx-auto grid w-full max-w-6xl gap-10 px-4 py-16 sm:px-6 sm:py-24 lg:grid-cols-2 lg:gap-16">
      <div>
        <h2 className="text-3xl font-extrabold tracking-tight sm:text-4xl">
          {t(($) => $.frontPage.getStarted.title)}
        </h2>
        <ol className="mt-10 flex flex-col gap-8">
          {t(($) => $.frontPage.getStarted.steps, { returnObjects: true }).map(
            ({ title, text }, index) => (
              <li key={title} className="flex gap-4">
                <span
                  aria-hidden="true"
                  className="flex size-10 shrink-0 items-center justify-center rounded-full bg-night-900 font-bold text-white dark:bg-night-700"
                >
                  {index + 1}
                </span>
                <div>
                  <h3 className="text-lg font-bold">{title}</h3>
                  <p className="mt-1 text-muted-foreground">{text}</p>
                </div>
              </li>
            ),
          )}
        </ol>
        <CiqStoreButton className="mt-10" />
      </div>

      <div className="flex flex-col gap-6 self-start rounded-3xl bg-night-sky p-6 text-white shadow-xl sm:p-10">
        <p className="flex items-baseline gap-2">
          <span className="text-5xl font-extrabold tracking-tight sm:text-6xl">
            {t(($) => $.frontPage.getStarted.price)}
          </span>
          <span className="text-xl text-night-300">
            {t(($) => $.frontPage.getStarted.priceUnit)}
          </span>
        </p>
        <ul className="flex flex-col gap-3">
          {t(($) => $.frontPage.getStarted.points, { returnObjects: true }).map(
            (point) => (
              <li key={point} className="flex gap-3">
                <CheckIcon
                  className="mt-0.5 size-5 shrink-0 text-sun-400"
                  aria-hidden="true"
                />
                {point}
              </li>
            ),
          )}
        </ul>
        <BuyButton>{t(($) => $.frontPage.hero.buy)}</BuyButton>
      </div>
    </section>
  );
};
