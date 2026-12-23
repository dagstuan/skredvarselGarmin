import { MenuIcon } from "lucide-react";
import { useState } from "react";
import { useTranslation } from "react-i18next";
import { Link as RouterLink } from "react-router";
import { useUser } from "../hooks/useUser";
import { cn } from "../lib/utils";
import { useCurrentRouteKey, usePathForCurrentLanguage } from "../paths";
import { BuyButton } from "./BuyButton";
import { LanguageSwitcher } from "./LanguageSwitcher";
import { Logo } from "./Logo";
import { Popover, PopoverContent, PopoverTrigger } from "./ui/popover";

type NavLinksProps = {
  itemClassName: string;
  onNavigate?: () => void;
};

const NavLinks = ({ itemClassName, onNavigate }: NavLinksProps) => {
  const { t } = useTranslation();
  const pathFor = usePathForCurrentLanguage();
  const currentRouteKey = useCurrentRouteKey();
  const { data: user, isPending } = useUser();

  const accountKey = user ? "account" : "login";
  const routeKeys = [
    "faq",
    ...(user?.isAdmin ? (["admin"] as const) : []),
    accountKey,
  ] as const;

  return routeKeys.map((routeKey) => (
    <li key={routeKey}>
      <RouterLink
        to={pathFor(routeKey)}
        onClick={onNavigate}
        aria-current={routeKey === currentRouteKey ? "page" : undefined}
        // Whether the user is signed in is only known after a request.
        className={cn(
          itemClassName,
          routeKey === accountKey && isPending && "invisible",
        )}
      >
        {t(($) => $.nav[routeKey])}
      </RouterLink>
    </li>
  ));
};

const MobileMenu = () => {
  const { t } = useTranslation();
  const [open, setOpen] = useState(false);

  return (
    <Popover open={open} onOpenChange={setOpen}>
      <PopoverTrigger
        className="flex size-10 cursor-pointer items-center justify-center rounded-full hover:bg-white/10 focus-visible:ring-4 focus-visible:ring-ring/40 focus-visible:outline-none aria-expanded:bg-white/15 md:hidden"
        aria-label={t(($) => $.nav.menu)}
      >
        <MenuIcon className="size-6" aria-hidden="true" />
      </PopoverTrigger>
      <PopoverContent
        align="end"
        aria-label={t(($) => $.nav.menu)}
        className="w-64 p-2"
      >
        <ul>
          <NavLinks
            onNavigate={() => setOpen(false)}
            itemClassName="block rounded-lg px-3 py-2.5 font-semibold outline-none hover:bg-muted focus-visible:bg-muted aria-[current=page]:bg-muted"
          />
        </ul>
      </PopoverContent>
    </Popover>
  );
};

// A floating bar, sticky at the top. It overlaps the dark band at the top of
// every page (the hero, or PageLayout's title), which leaves room for it.
export const Nav = () => {
  const { t } = useTranslation();
  const pathFor = usePathForCurrentLanguage();

  return (
    <header className="pointer-events-none sticky top-0 z-40 -mb-16 px-2 pt-2 text-white sm:-mb-17 sm:px-4 sm:pt-3">
      <div className="pointer-events-auto mx-auto flex h-14 w-full max-w-6xl items-center justify-between gap-2 rounded-full bg-night-900/90 pr-2 pl-3 shadow-[inset_0_1px_0_rgb(255_255_255/0.22)] backdrop-blur-md">
        <RouterLink
          to={pathFor("home")}
          className="-ml-1 min-w-0 rounded-full p-1 pr-3 focus-visible:ring-4 focus-visible:ring-ring/40 focus-visible:outline-none"
          aria-label={t(($) => $.nav.title)}
        >
          <Logo />
        </RouterLink>

        <nav
          aria-label={t(($) => $.nav.menu)}
          className="flex shrink-0 items-center gap-1"
        >
          <ul className="hidden items-center gap-1 md:flex">
            <NavLinks itemClassName="rounded-full px-3 py-1.5 text-sm font-semibold text-white/90 hover:bg-white/10 hover:text-white focus-visible:ring-4 focus-visible:ring-ring/40 focus-visible:outline-none aria-[current=page]:bg-white/15 aria-[current=page]:text-white" />
          </ul>
          <LanguageSwitcher />
          <BuyButton size="default">{t(($) => $.nav.buy)}</BuyButton>
          <MobileMenu />
        </nav>
      </div>
    </header>
  );
};
