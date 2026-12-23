import { useTranslation } from "react-i18next";
import {
  FaApplePay,
  FaCreditCard,
  FaGooglePay,
  FaStripe,
} from "react-icons/fa";
import { cn } from "../../lib/utils";
import { buildBackendUrl, useCurrentLanguage } from "../../paths";
import { buttonVariants } from "../ui/button";

export const StripeButton = ({ watchKey }: { watchKey?: string | null }) => {
  const { t } = useTranslation();
  const language = useCurrentLanguage();

  return (
    <div className="flex flex-col items-center gap-1.5">
      <a
        href={buildBackendUrl("/createStripeSubscription", language, {
          watchKey,
        })}
        className={cn(
          buttonVariants({ variant: "outline", size: "lg" }),
          "w-full",
        )}
      >
        {t(($) => $.buttons.stripe.buySubscriptionWith)}
        <FaStripe title="Stripe" className="size-auto h-10 w-12" />
      </a>
      <div className="flex items-center gap-3 text-muted-foreground">
        <FaCreditCard
          title={t(($) => $.buttons.stripe.card)}
          className="h-4 w-auto"
        />
        <FaApplePay
          title={t(($) => $.buttons.stripe.applePay)}
          className="h-7 w-auto"
        />
        <FaGooglePay
          title={t(($) => $.buttons.stripe.googlePay)}
          className="h-7 w-auto"
        />
      </div>
    </div>
  );
};
