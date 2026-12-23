import { routeMeta } from "../meta";
import type { AppRouteHandle } from "../paths";
import { AdminPage } from "../Components/Admin/AdminPage";
import { RequireAdmin } from "../Components/Admin/RequireAdmin";

export const handle: AppRouteHandle = { routeKey: "admin" };
export const meta = routeMeta("admin");

const Page = () => (
  <RequireAdmin>
    <AdminPage />
  </RequireAdmin>
);

export default Page;
