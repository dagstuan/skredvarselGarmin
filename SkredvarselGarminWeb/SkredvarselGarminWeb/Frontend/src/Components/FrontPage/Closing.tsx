import { useTranslation } from "react-i18next";
import { BuyButton } from "../BuyButton";
import { CiqStoreButton } from "../CiqStoreButton";

export const Closing = () => {
  const { t } = useTranslation();

  return (
    <section className="bg-night-sky text-white">
      <div className="mx-auto flex w-full max-w-3xl flex-col items-center gap-6 px-4 py-20 text-center sm:px-6 sm:py-24">
        <h2 className="text-4xl font-extrabold tracking-tight sm:text-5xl">
          {t(($) => $.frontPage.closing.title)}
        </h2>
        <p className="text-lg text-night-300">
          {t(($) => $.frontPage.closing.text)}
        </p>
        <div className="flex flex-wrap items-center justify-center gap-4">
          <BuyButton>{t(($) => $.frontPage.hero.buy)}</BuyButton>
          <CiqStoreButton />
        </div>
      </div>
    </section>
  );
};
