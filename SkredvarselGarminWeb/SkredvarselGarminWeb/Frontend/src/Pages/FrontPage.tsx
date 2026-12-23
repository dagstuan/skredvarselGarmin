import { FrontPage } from "../Components/FrontPage/FrontPage";
import { routeMeta } from "../meta";
import type { AppRouteHandle } from "../paths";

export const handle: AppRouteHandle = { routeKey: "home" };
export const meta = routeMeta("home");

export default FrontPage;
