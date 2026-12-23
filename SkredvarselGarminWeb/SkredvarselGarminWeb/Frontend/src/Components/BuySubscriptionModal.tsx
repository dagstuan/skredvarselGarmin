import {
  Dialog,
  DialogPopup,
  DialogTitle,
  DialogHeader,
  DialogDescription,
} from "./ui/dialog";
import { ReactElement, useState, useEffect } from "react";
import { Link as RouterLink, useSearchParams } from "react-router";
import { useTranslation } from "react-i18next";
import { useEmailLogin } from "../hooks/useEmailLogin";
import { useNavigateOnClose } from "../hooks/useNavigateOnClose";
import { useNavigateToAccountIfLoggedIn } from "../hooks/useNavigateToAccountIfLoggedIn";
import { useUser } from "../hooks/useUser";
import { BuyOptions } from "./BuyOptions";
import { EmailSent } from "./LoginModal/EmailSent";
import { LoginContent } from "./LoginModal/LoginContent";
import { usePathForCurrentLanguage } from "../paths";
import { LanguageSwitcher } from "./LanguageSwitcher";

type BuySubscriptionModalProps = {
  headerText?: string;
  informationElement?: ReactElement;
  showLogin?: boolean;
};

export const BuySubscriptionModal = (props: BuySubscriptionModalProps) => {
  const { t } = useTranslation();
  const pathFor = usePathForCurrentLanguage();
  const { headerText, informationElement, showLogin = false } = props;

  const resolvedHeaderText = headerText ?? t(($) => $.buySubscription.title);
  const resolvedInformationElement = informationElement ?? (
    <div className="flex flex-col gap-1">
      <p className="font-semibold">{t(($) => $.buySubscription.infoLine1)}</p>
      <p>
        {t(($) => $.buySubscription.infoLine2)}{" "}
        {t(($) => $.buySubscription.infoLine3)}
      </p>
    </div>
  );

  const [searchParams] = useSearchParams();
  const watchKey = searchParams.get("watchKey");

  const { data: user, isLoading: isLoadingUser } = useUser();

  useNavigateToAccountIfLoggedIn(user, isLoadingUser, watchKey);

  const { isClosing, onClose } = useNavigateOnClose("home");

  // Delay opening to allow mount animation
  const [shouldOpen, setShouldOpen] = useState(false);
  useEffect(() => {
    if (!isLoadingUser) {
      const timer = setTimeout(() => setShouldOpen(true), 10);
      return () => clearTimeout(timer);
    }
  }, [isLoadingUser]);

  const {
    email,
    showSentEmail,
    error,
    handleEmailInputChange,
    handleSubmit,
    isPending,
  } = useEmailLogin(watchKey);

  return (
    <Dialog
      open={shouldOpen && !isClosing}
      onOpenChange={(open) => !open && onClose()}
    >
      <DialogPopup className="flex flex-col items-center">
        {/* The nav's switcher is behind the backdrop, and this modal can be the
            first page people see, e.g. when opened from the watch. */}
        <div className="absolute top-3 right-14 z-10">
          <LanguageSwitcher buttonClassName="size-9 px-0 text-xl" />
        </div>
        <DialogHeader className="w-full pr-24 pb-4">
          <DialogTitle>{resolvedHeaderText}</DialogTitle>
          <DialogDescription className="sr-only">
            {t(($) => $.buySubscription.srDescription)}
          </DialogDescription>
        </DialogHeader>
        <div className="w-full">
          {!showSentEmail && (
            <div className="flex w-full flex-col gap-6">
              {resolvedInformationElement && (
                <div className="rounded-xl bg-mist-100 p-4 text-left">
                  {resolvedInformationElement}
                </div>
              )}

              <BuyOptions watchKey={watchKey} />
              <RouterLink
                to={pathFor("salesConditions")}
                className="self-center text-sm text-muted-foreground underline underline-offset-4 hover:text-foreground"
              >
                {t(($) => $.salesConditions.title)}
              </RouterLink>

              {showLogin && (
                <div className="-mx-1 flex flex-col gap-5 rounded-2xl bg-mist-100 p-5 sm:p-6">
                  <h2 className="text-center text-lg font-bold">
                    {t(($) => $.login.loginManageSubscription)}
                  </h2>
                  <LoginContent
                    watchKey={watchKey}
                    email={email}
                    handleEmailInputChange={handleEmailInputChange}
                    handleSubmit={handleSubmit}
                    error={error}
                    isPending={isPending}
                  />
                </div>
              )}
            </div>
          )}
          {showSentEmail && <EmailSent />}
        </div>
      </DialogPopup>
    </Dialog>
  );
};
