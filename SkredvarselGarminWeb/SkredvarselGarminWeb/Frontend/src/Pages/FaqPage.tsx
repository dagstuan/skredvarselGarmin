import { FaqPage } from "../Components/FaqPage";
import { routeMeta } from "../meta";
import type { AppRouteHandle } from "../paths";

export const handle: AppRouteHandle = { routeKey: "faq" };
export const meta = routeMeta("faq");

export default FaqPage;
