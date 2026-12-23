import { useTranslation } from "react-i18next";
import { FaqList } from "./Faq/FaqList";
import { PageLayout } from "./PageLayout";

export const FaqPage = () => {
  const { t } = useTranslation();

  return (
    <PageLayout title={t(($) => $.faq.title)}>
      <FaqList />
    </PageLayout>
  );
};
