import { PrivacyPolicy } from "../Components/PrivacyPolicy";
import { routeMeta } from "../meta";
import type { AppRouteHandle } from "../paths";

export const handle: AppRouteHandle = { routeKey: "privacy" };
export const meta = routeMeta("privacy");

export default PrivacyPolicy;
