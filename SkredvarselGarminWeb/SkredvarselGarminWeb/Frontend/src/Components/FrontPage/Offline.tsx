import { useTranslation } from "react-i18next";
import { PhotoBackdrop } from "../PhotoBackdrop";

// A wide photo between the features and the price.
export const Offline = () => {
  const { t } = useTranslation();

  return (
    <section className="relative flex min-h-[28rem] items-end overflow-hidden bg-night-sky text-white sm:min-h-[36rem]">
      <PhotoBackdrop name="offline" className="object-[50%_60%]" />
      <div
        aria-hidden="true"
        className="absolute inset-0 bg-linear-to-t from-night-950/90 via-night-950/40 to-transparent"
      />
      <div className="relative mx-auto w-full max-w-6xl px-4 pt-40 pb-12 sm:px-6 sm:pb-16">
        <h2 className="text-3xl font-extrabold tracking-tight sm:text-5xl">
          {t(($) => $.frontPage.offline.title)}
        </h2>
        <p className="mt-4 max-w-2xl text-lg leading-relaxed text-white/85">
          {t(($) => $.frontPage.offline.text)}
        </p>
      </div>
    </section>
  );
};
