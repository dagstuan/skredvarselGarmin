import { Outlet } from "react-router";
import { Closing } from "./Closing";
import { FaqExcerpt } from "./FaqExcerpt";
import { Features } from "./Features";
import { GetStarted } from "./GetStarted";
import { Hero } from "./Hero";
import { Offline } from "./Offline";
import { SisterSites } from "./SisterSites";

// The account, subscribe, add watch and login modals open on top of the front
// page through the <Outlet />.
export const FrontPage = () => (
  <>
    <Hero />
    <Features />
    <Offline />
    <GetStarted />
    <FaqExcerpt />
    <SisterSites />
    <Closing />
    <Outlet />
  </>
);
