import { AccountPage } from "../Components/AccountPage/AccountPage";
import { routeMeta } from "../meta";
import type { AppRouteHandle } from "../paths";

export const handle: AppRouteHandle = { routeKey: "account" };
export const meta = routeMeta("account");

export default AccountPage;
