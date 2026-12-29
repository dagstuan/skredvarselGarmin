import { useEffect, useRef } from "react";
import { XIcon } from "lucide-react";
import { Link as RouterLink, useNavigate, useSearchParams } from "react-router";
import { useTranslation } from "react-i18next";
import { useNavigateOnClose } from "../../hooks/useNavigateOnClose";
import { useUser } from "../../hooks/useUser";
import { useAddWatch } from "../../hooks/useWatches";
import {
  Drawer,
  DrawerPopup,
  DrawerClose,
  DrawerTitle,
  DrawerDescription,
} from "../ui/drawer";
import { Button } from "../ui/button";
import { AccountSection } from "./AccountSection";
import { PersonalInfo } from "./PersonalInfo";
import { Subscription } from "./Subscription";
import { Watches } from "./Watches";
import { usePathForCurrentLanguage, watchKeySearch } from "../../paths";

export const AccountPage = () => {
  const { t } = useTranslation();
  const { data: user, isLoading: isLoadingUser } = useUser();
  const pathFor = usePathForCurrentLanguage();

  const navigate = useNavigate();

  const { isClosing, onClose } = useNavigateOnClose("home");

  const [searchParams, setSearchParams] = useSearchParams();
  const watchKey = searchParams.get("watchKey");

  // Signed-out users sign in first, keeping the watch code so the watch is
  // added when they come back.
  useEffect(() => {
    if (!user && !isLoadingUser) {
      navigate(pathFor("login", { search: watchKeySearch(watchKey) }), {
        replace: true,
      });
    }
  }, [isLoadingUser, navigate, pathFor, user, watchKey]);
  const handledWatchKeyRef = useRef<string | null>(null);

  const { mutate: mutateAddWatch } = useAddWatch(undefined, () => {
    searchParams.delete("watchKey");
    setSearchParams(searchParams, {
      replace: true,
      preventScrollReset: true,
    });
  });

  useEffect(() => {
    if (!watchKey) {
      handledWatchKeyRef.current = null;
      return;
    }

    if (!user || handledWatchKeyRef.current === watchKey) {
      return;
    }

    handledWatchKeyRef.current = watchKey;
    mutateAddWatch(watchKey);
  }, [mutateAddWatch, user, watchKey]);

  return (
    <Drawer
      autoFocus
      open={!isClosing}
      onOpenChange={(open) => !open && onClose()}
      direction="right"
    >
      <DrawerPopup
        className="w-full overflow-hidden p-0 select-text focus:outline-none"
        // Toasts render in their own portal, so the drawer sees clicks on them
        // as outside clicks and would close itself.
        onPointerDownOutside={(event) => {
          if (
            event.target instanceof Element &&
            event.target.closest("[data-toast-viewport='true']")
          ) {
            event.preventDefault();
          }
        }}
      >
        <DrawerTitle className="sr-only">
          {t(($) => $.account.pageTitle)}
        </DrawerTitle>
        <DrawerDescription className="sr-only">
          {t(($) => $.account.srDescription)}
        </DrawerDescription>
        <DrawerClose className="absolute top-4 right-4 z-10 inline-flex size-9 cursor-pointer items-center justify-center rounded-full bg-night-800 text-white transition-colors hover:bg-night-700 focus-visible:ring-4 focus-visible:ring-ring/40 focus-visible:outline-none">
          <XIcon className="size-5" />
          <span className="sr-only">{t(($) => $.common.close)}</span>
        </DrawerClose>
        <div
          className="h-full overflow-y-auto bg-background select-text"
          data-vaul-no-drag
        >
          <div className="bg-night-sky px-5 pt-6 pb-8 text-white">
            <h2 className="pr-10 text-2xl font-extrabold tracking-tight">
              {t(($) => $.account.pageTitle)}
            </h2>
            <p className="mt-2 text-night-300">
              {t(($) => $.account.faqPromptPrefix)}
              <RouterLink
                to={pathFor("faq")}
                className="font-semibold text-white underline hover:no-underline"
              >
                {t(($) => $.account.faqPromptLink)}
              </RouterLink>
              {t(($) => $.account.faqPromptSuffix)}
            </p>
            {user?.isAdmin && (
              <Button
                nativeButton={false}
                variant="ghost"
                size="sm"
                className="mt-4 border-white/20 bg-white/10 px-4 hover:bg-white/20 focus-visible:bg-white/20"
                render={<RouterLink to={pathFor("admin")} />}
              >
                {t(($) => $.account.adminLink)}
              </Button>
            )}
          </div>

          <div className="flex flex-col gap-4 p-4">
            <Subscription />

            <AccountSection title={t(($) => $.account.watchesHeading)}>
              <Watches />
            </AccountSection>

            <AccountSection title={t(($) => $.account.personalInfoHeading)}>
              <PersonalInfo />
            </AccountSection>

            <Button
              nativeButton={false}
              className="self-start"
              render={(props) => <a {...props} href="/logout" />}
              variant="outline"
            >
              {t(($) => $.account.logout)}
            </Button>
          </div>
        </div>
      </DrawerPopup>
    </Drawer>
  );
};
