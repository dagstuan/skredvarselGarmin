import { useTranslation } from "react-i18next";
import { buildBackendUrl, useCurrentLanguage } from "../paths";
import { StripeButton } from "./Buttons/StripeButton";
import { VippsButton } from "./Buttons/VippsButton";
import { OrDivider } from "./OrDivider";

// The ways to pay, in the buy modal and on the account page.
export const BuyOptions = ({ watchKey }: { watchKey?: string | null }) => {
  const { t } = useTranslation();
  const language = useCurrentLanguage();

  return (
    <div className="flex w-full flex-col gap-4">
      <VippsButton
        text={t(($) => $.buttons.vipps.buySubscriptionWith)}
        link={buildBackendUrl("/createVippsAgreement", language, { watchKey })}
      />
      <OrDivider />
      <StripeButton watchKey={watchKey} />
    </div>
  );
};
