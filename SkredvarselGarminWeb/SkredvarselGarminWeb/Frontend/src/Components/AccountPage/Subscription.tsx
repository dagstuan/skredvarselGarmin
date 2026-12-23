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
import { buildBackendUrl, useCurrentLanguage } from "../../paths";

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

export const Subscription = () => {
  const { t } = useTranslation();
  const language = useCurrentLanguage();
  const { data: subscription, isLoading: isSubscriptionLoading } =
    useSubscription();

  const stopSubscription = useStopVippsAgreement();
  const reactivateSubscription = useReactivateVippsAgreement();

  if (isSubscriptionLoading) {
    return (
      <div className="flex items-center justify-center">
        <Spinner className="size-5" />
      </div>
    );
  }

  if (!subscription) {
    return (
      <div className="flex w-full flex-col gap-3">
        <p>{t(($) => $.account.subscription.none)}</p>

        <BuyOptions />
      </div>
    );
  }

  const {
    subscriptionType,
    nextChargeDate,
    stripeSubscriptionStatus,
    vippsAgreementStatus,
    vippsConfirmationUrl,
  } = subscription;

  if (
    subscriptionType === "Vipps" &&
    vippsAgreementStatus === "PENDING" &&
    vippsConfirmationUrl
  ) {
    return (
      <div className="flex w-full flex-col gap-3">
        <p>{t(($) => $.account.subscription.pending)}</p>

        <VippsButton
          text={t(($) => $.buttons.vipps.goTo)}
          link={vippsConfirmationUrl}
        />
      </div>
    );
  }

  const formattedNextChargeDate = nextChargeDate
    ? formatDate(nextChargeDate, language)
    : "";

  if (subscriptionType === "Vipps" && vippsAgreementStatus === "UNSUBSCRIBED") {
    return (
      <>
        <p>
          {t(($) => $.account.subscription.canceled, {
            date: formattedNextChargeDate,
          })}
        </p>

        <Button
          variant="accent"
          disabled={reactivateSubscription.isPending}
          onClick={() => reactivateSubscription.mutate()}
        >
          {t(($) => $.account.subscription.reactivate)}
        </Button>
      </>
    );
  }

  if (
    subscriptionType === "Stripe" &&
    stripeSubscriptionStatus === "UNSUBSCRIBED"
  ) {
    return (
      <>
        <p>
          {t(($) => $.account.subscription.canceled, {
            date: formattedNextChargeDate,
          })}
        </p>

        <StripeCustomerPortalButton />
      </>
    );
  }

  return (
    <>
      <p>
        {t(($) => $.account.subscription.active)}{" "}
        {formattedNextChargeDate &&
          t(($) => $.account.subscription.renewsOn, {
            date: formattedNextChargeDate,
          })}
      </p>

      {subscriptionType === "Vipps" ? (
        <Button
          variant="secondary"
          disabled={stopSubscription.isPending}
          onClick={() => stopSubscription.mutate()}
        >
          {t(($) => $.account.subscription.cancel)}
        </Button>
      ) : (
        <StripeCustomerPortalButton />
      )}
    </>
  );
};
