import { CheckIcon } from "lucide-react";
import { useTranslation } from "react-i18next";
import { cn } from "../../lib/utils";
import { WatchScreen } from "../WatchScreen";

const features = [
  { key: "overview", screens: ["timelines", "swedishAreas", "glance"] },
  {
    key: "forecast",
    screens: ["problems", "maintext", "mountainWeather", "snowpackHistory"],
  },
  { key: "dataField", screens: ["dataFieldAll", "dataFieldElevation"] },
] as const;

// The text on one side and the screens on the other, switching sides and
// background for every other feature.
export const Features = () => {
  const { t } = useTranslation();

  return features.map(({ key, screens }, index) => {
    const isOdd = index % 2 === 1;

    return (
      <section key={key} className={cn(isOdd && "bg-card")}>
        <div className="mx-auto grid w-full max-w-6xl items-center gap-10 px-4 py-16 sm:px-6 sm:py-24 lg:grid-cols-2 lg:gap-16">
          <div className={cn("flex flex-col gap-5", isOdd && "lg:order-2")}>
            <p className="text-sm font-bold tracking-wider text-link uppercase">
              {t(($) => $.frontPage.features[key].eyebrow)}
            </p>
            <h2 className="text-3xl font-extrabold tracking-tight sm:text-4xl">
              {t(($) => $.frontPage.features[key].title)}
            </h2>
            <p className="text-lg leading-relaxed text-foreground/80">
              {t(($) => $.frontPage.features[key].text)}
            </p>
            <ul className="flex flex-col gap-3">
              {t(($) => $.frontPage.features[key].points, {
                returnObjects: true,
              }).map((point) => (
                <li key={point} className="flex items-start gap-3">
                  <CheckIcon
                    className="mt-0.5 size-5 shrink-0 text-success"
                    aria-hidden="true"
                  />
                  {point}
                </li>
              ))}
            </ul>
          </div>

          <div className="flex flex-wrap justify-center gap-x-6 gap-y-8">
            {screens.map((name) => (
              <figure key={name} className="w-[calc(50%-0.75rem)] max-w-60">
                <WatchScreen name={name} />
                <figcaption className="mt-4 text-center text-sm font-bold">
                  {t(($) => $.frontPage.captions[name])}
                </figcaption>
              </figure>
            ))}
          </div>
        </div>
      </section>
    );
  });
};
