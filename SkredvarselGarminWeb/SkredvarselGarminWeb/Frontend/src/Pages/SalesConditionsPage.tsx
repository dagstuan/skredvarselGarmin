import { SalesConditions } from "../Components/SalesConditions";
import { routeMeta } from "../meta";
import type { AppRouteHandle } from "../paths";

export const handle: AppRouteHandle = { routeKey: "salesConditions" };
export const meta = routeMeta("salesConditions");

export default SalesConditions;
