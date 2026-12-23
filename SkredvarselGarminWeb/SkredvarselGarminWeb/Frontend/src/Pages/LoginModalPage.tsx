import { LoginModal } from "../Components/LoginModal/LoginModal";
import { routeMeta } from "../meta";
import type { AppRouteHandle } from "../paths";

export const handle: AppRouteHandle = { routeKey: "login" };
export const meta = routeMeta("login");

export default LoginModal;
