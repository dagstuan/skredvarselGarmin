import { useTranslation } from "react-i18next";
import { intlLocales, type AppLanguage } from "../../i18n/resources";
import {
  useReactivateVippsAgreement,
  useStopVippsAgreement,
  useSubscription,
} from "../../hooks/useSubscription";
import { BuyOptions } from "../BuyOptions";
import { VippsButton } from "../Buttons/VippsButton";
import { Button } from "../ui/button";
import { Spinner } from "../ui/spinner";
import { cn } from "../../lib/utils";
import { buildBackendUrl, useCurrentLanguage } from "../../paths";
import type { Subscription as SubscriptionResponse } from "../../types";
import { AccountSection } from "./AccountSection";

type SubscriptionData = SubscriptionResponse<"Vipps" | "Stripe">;

const StripeCustomerPortalButton = () => {
  const { t } = useTranslation();
  const language = useCurrentLanguage();

  return (
    <Button
      nativeButton={false}
      render={(props) => (
        <a
          {...props}
          href={buildBackendUrl("/stripe-customer-portal", language)}
        />
      )}
      variant="outline"
    >
      {t(($) => $.buttons.stripe.manageInStripe)}
    </Button>
  );
};

// Formats a "yyyy-MM-dd" date from the backend. Parsed as a local date, since
// new Date("yyyy-MM-dd") is UTC and can show the previous day.
const formatDate = (date: string, language: AppLanguage) => {
  const [year, month, day] = date.split("-").map(Number);

  return new Intl.DateTimeFormat(intlLocales[language], {
    dateStyle: "long",
  }).format(new Date(year, month - 1, day));
};

const statusDots = {
  active: "bg-success",
  pending: "bg-accent",
  canceled: "bg-night-300",
};

type Status = keyof typeof statusDots;

const getStatus = ({
  subscriptionType,
  vippsAgreementStatus,
  stripeSubscriptionStatus,
}: SubscriptionData): Status => {
  switch (
    subscriptionType === "Vipps"
      ? vippsAgreementStatus
      : stripeSubscriptionStatus
  ) {
    case "PENDING":
      return "pending";
    case "UNSUBSCRIBED":
      return "canceled";
    default:
      return "active";
  }
};

const StatusBadge = ({ status }: { status: Status }) => {
  const { t } = useTranslation();

  return (
    <span className="inline-flex items-center gap-1.5 rounded-full bg-muted px-2.5 py-1 text-sm font-semibold">
      <span className={cn("size-2 rounded-full", statusDots[status])} />
      {t(($) => $.account.subscription.status[status])}
    </span>
  );
};

const VippsAgreementButton = ({ isActive }: { isActive: boolean }) => {
  const { t } = useTranslation();
  const stop = useStopVippsAgreement();
  const reactivate = useReactivateVippsAgreement();
  const { mutate, isPending } = isActive ? stop : reactivate;

  return (
    <Button
      variant={isActive ? "outline" : "accent"}
      disabled={isPending}
      onClick={() => mutate()}
    >
      {isActive
        ? t(($) => $.account.subscription.cancel)
        : t(($) => $.account.subscription.reactivate)}
    </Button>
  );
};

const SubscriptionDetails = ({
  subscription: { subscriptionType, nextChargeDate, vippsConfirmationUrl },
  status,
}: {
  subscription: SubscriptionData;
  status: Status;
}) => {
  const { t } = useTranslation();
  const language = useCurrentLanguage();

  if (status === "pending") {
    return (
      <>
        <p>{t(($) => $.account.subscription.pending)}</p>
        {vippsConfirmationUrl && (
          <VippsButton
            text={t(($) => $.buttons.vipps.goTo)}
            link={vippsConfirmationUrl}
          />
        )}
      </>
    );
  }

  const isActive = status === "active";

  return (
    <div className="flex flex-col items-start gap-4">
      {isActive && <p>{t(($) => $.account.subscription.thanks)}</p>}

      {nextChargeDate && (
        <dl>
          <dt className="text-sm text-muted-foreground">
            {isActive
              ? t(($) => $.account.subscription.renewsOn)
              : t(($) => $.account.subscription.accessUntil)}
          </dt>
          <dd className="font-semibold">
            {formatDate(nextChargeDate, language)}
          </dd>
        </dl>
      )}

      {subscriptionType === "Vipps" ? (
        <VippsAgreementButton isActive={isActive} />
      ) : (
        <StripeCustomerPortalButton />
      )}
    </div>
  );
};

export const Subscription = () => {
  const { t } = useTranslation();
  const { data: subscription, isLoading } = useSubscription();
  const status = subscription && getStatus(subscription);

  return (
    <AccountSection
      title={t(($) => $.account.subscriptionHeading)}
      badge={status && <StatusBadge status={status} />}
    >
      {isLoading ? (
        <Spinner className="size-5 self-center" />
      ) : subscription && status ? (
        <SubscriptionDetails subscription={subscription} status={status} />
      ) : (
        <>
          <p>{t(($) => $.account.subscription.none)}</p>
          <BuyOptions />
        </>
      )}
    </AccountSection>
  );
};
