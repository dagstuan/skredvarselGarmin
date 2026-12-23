import { CheckIcon } from "lucide-react";
import { useTranslation } from "react-i18next";
import { BuyButton } from "../BuyButton";
import { CiqStoreButton } from "../CiqStoreButton";
import { PhotoBackdrop } from "../PhotoBackdrop";
import { WatchPicture } from "../WatchPicture";

// The nav floats over the top of the hero; the top padding makes room for it.
export const Hero = () => {
  const { t } = useTranslation();

  return (
    <section className="relative overflow-hidden bg-night-sky text-white">
      <PhotoBackdrop name="hero" priority className="object-[60%_60%]" />
      {/* Keeps the text readable on the photo. */}
      <div
        aria-hidden="true"
        className="absolute inset-0 bg-linear-to-b from-night-950/80 via-night-950/60 to-night-950/80 lg:bg-linear-to-r lg:from-night-950/90 lg:via-night-950/60 lg:to-night-950/10"
      />
      <div className="relative mx-auto grid w-full max-w-6xl items-center gap-10 px-4 pt-28 pb-14 sm:px-6 sm:pt-33 lg:grid-cols-[1.15fr_0.85fr] lg:pt-37 lg:pb-24">
        <div className="flex flex-col items-start gap-6">
          <p className="rounded-full bg-white/10 px-3 py-1 text-sm font-semibold text-sun-300 ring-1 ring-white/15">
            {t(($) => $.frontPage.hero.eyebrow)}
          </p>
          <h1 className="text-[2.5rem] leading-[1.05] font-extrabold tracking-tight sm:text-6xl lg:text-[4rem]">
            {t(($) => $.frontPage.hero.title)}
          </h1>
          <p className="max-w-xl text-lg leading-relaxed text-white/85 sm:text-xl">
            {t(($) => $.frontPage.hero.lead)}
          </p>
          <div className="flex flex-wrap items-center gap-4 pt-2">
            <BuyButton>{t(($) => $.frontPage.hero.buy)}</BuyButton>
            <CiqStoreButton />
          </div>
          <p className="flex gap-2 font-semibold text-sun-300">
            <CheckIcon className="mt-0.5 size-5 shrink-0" aria-hidden="true" />
            {t(($) => $.frontPage.hero.note)}
          </p>
        </div>

        {/* The app's front screen, with a forecast behind it. */}
        <div className="relative mx-auto flex w-full max-w-sm lg:max-w-none">
          <WatchPicture
            name="timelines"
            alt={t(($) => $.frontPage.captions.timelines)}
            priority
            className="relative z-10 w-3/5 drop-shadow-2xl"
          />
          <WatchPicture
            name="problems"
            alt={t(($) => $.frontPage.captions.problems)}
            priority
            className="-ml-[12%] w-1/2 translate-y-[22%] drop-shadow-2xl"
          />
        </div>
      </div>
    </section>
  );
};
