import { useTranslation } from "react-i18next";
import { PageLayout, PageSection } from "./PageLayout";

const sections = [
  "seller",
  "buyer",
  "payment",
  "fees",
  "renewal",
  "delivery",
  "cancellation",
  "withdrawal",
  "disputeResolution",
  "defects",
] as const;

export const SalesConditions = () => {
  const { t } = useTranslation();

  return (
    <PageLayout
      title={t(($) => $.salesConditions.title)}
      intro={<p>{t(($) => $.salesConditions.intro)}</p>}
      className="flex flex-col gap-10"
    >
      {sections.map((section) => (
        <PageSection
          key={section}
          title={t(($) => $.salesConditions[section].title)}
        >
          <p className="whitespace-pre-line">
            {t(($) => $.salesConditions[section].paragraph)}
          </p>
        </PageSection>
      ))}
    </PageLayout>
  );
};
