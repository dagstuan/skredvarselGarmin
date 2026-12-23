import { Spinner } from "../ui/spinner";
import { useAdminData } from "../../hooks/useAdminData";
import { useTranslation } from "react-i18next";
import { PageLayout } from "../PageLayout";

export const AdminPage = () => {
  const { t } = useTranslation();
  const { data: adminData, isLoading } = useAdminData();

  if (isLoading || !adminData) {
    return (
      <div className="flex items-center justify-center p-8">
        <Spinner className="size-8" />
      </div>
    );
  }

  const stats = [
    ["numberOfUsers", adminData.numUsers],
    ["watches", adminData.watches],
    ["staleUsers", adminData.staleUsers.length],
    ["activeAgreements", adminData.activeAgreements],
    ["unsubscribedAgreements", adminData.unsubscribedAgreements],
    [
      "activeOrUnsubscribedAgreements",
      adminData.activeOrUnsubscribedAgreements,
    ],
  ] as const;

  return (
    <PageLayout title={t(($) => $.admin.title)}>
      <dl className="grid grid-cols-2 gap-4 md:grid-cols-3">
        {stats.map(([label, value]) => (
          <div
            key={label}
            className="flex flex-col-reverse gap-1 rounded-2xl bg-card p-5 ring-1 ring-border"
          >
            <dt className="text-sm font-medium text-muted-foreground">
              {t(($) => $.admin[label])}
            </dt>
            <dd className="text-3xl font-extrabold tracking-tight">{value}</dd>
          </div>
        ))}
      </dl>
    </PageLayout>
  );
};
