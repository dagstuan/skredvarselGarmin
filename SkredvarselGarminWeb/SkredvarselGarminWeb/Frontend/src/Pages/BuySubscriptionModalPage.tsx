import { BuySubscriptionModal } from "../Components/BuySubscriptionModal";
import { routeMeta } from "../meta";
import type { AppRouteHandle } from "../paths";

export const handle: AppRouteHandle = { routeKey: "subscribe" };
export const meta = routeMeta("subscribe");

export default BuySubscriptionModal;
