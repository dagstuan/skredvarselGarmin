import { ArrowRightIcon } from "lucide-react";
import { useTranslation } from "react-i18next";
import { Link as RouterLink } from "react-router";
import { usePathForCurrentLanguage } from "../../paths";
import { FaqList } from "../Faq/FaqList";

export const FaqExcerpt = () => {
  const { t } = useTranslation();
  const pathFor = usePathForCurrentLanguage();

  return (
    <section className="bg-card">
      <div className="mx-auto grid w-full max-w-6xl gap-10 px-4 py-16 sm:px-6 sm:py-24 md:grid-cols-[1fr_2fr]">
        <div>
          <h2 className="text-3xl font-extrabold tracking-tight sm:text-4xl">
            {t(($) => $.frontPage.faq.title)}
          </h2>
          <RouterLink
            to={pathFor("faq")}
            className="mt-6 inline-flex items-center gap-2 font-semibold text-link hover:underline"
          >
            {t(($) => $.frontPage.faq.more)}
            <ArrowRightIcon className="size-4" aria-hidden="true" />
          </RouterLink>
        </div>
        <FaqList
          topics={[
            "compatibleWatches",
            "updateFrequency",
            "internetConnection",
            "beaconInterference",
            "whyPaid",
          ]}
        />
      </div>
    </section>
  );
};
