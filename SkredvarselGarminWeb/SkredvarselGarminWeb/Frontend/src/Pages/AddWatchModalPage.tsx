import { routeMeta } from "../meta";
import type { AppRouteHandle } from "../paths";
import { BuySubscriptionModal } from "../Components/BuySubscriptionModal";
import { useTranslation } from "react-i18next";

export const handle: AppRouteHandle = { routeKey: "addWatch" };
export const meta = routeMeta("addWatch");

const Page = () => {
  const { t } = useTranslation();

  return (
    <BuySubscriptionModal
      headerText={t(($) => $.account.watches.addWatchLabel)}
      informationElement={
        <div className="flex flex-col gap-2">
          <p>{t(($) => $.buySubscription.addWatchLine1)}</p>
          <p>{t(($) => $.buySubscription.addWatchLine2)}</p>
        </div>
      }
      showLogin
    />
  );
};

export default Page;
