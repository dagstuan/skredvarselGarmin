import {
  Dialog,
  DialogPopup,
  DialogTitle,
  DialogHeader,
  DialogDescription,
} from "../ui/dialog";
import { useNavigateOnClose } from "../../hooks/useNavigateOnClose";
import { LoginContent } from "./LoginContent";
import { EmailSent } from "./EmailSent";
import { useEmailLogin } from "../../hooks/useEmailLogin";
import { useTranslation } from "react-i18next";
import { useSearchParams } from "react-router";

export const LoginModal = () => {
  const { t } = useTranslation();

  const { isClosing, onClose } = useNavigateOnClose("home");
  // Set by the backend when a magic link can't be used.
  const [searchParams] = useSearchParams();
  const linkError = searchParams.get("error");
  const watchKey = searchParams.get("watchKey");

  const {
    email,
    showSentEmail,
    error,
    handleEmailInputChange,
    handleSubmit,
    isPending,
  } = useEmailLogin(watchKey);

  return (
    <Dialog open={!isClosing} onOpenChange={(open) => !open && onClose()}>
      <DialogPopup className="flex flex-col items-center">
        <DialogHeader className="w-full pb-4">
          <DialogTitle>
            {!showSentEmail
              ? t(($) => $.login.title)
              : t(($) => $.login.emailSentTitle)}
          </DialogTitle>
          <DialogDescription className="sr-only">
            {!showSentEmail
              ? t(($) => $.login.loginDescription)
              : t(($) => $.login.emailSentDescription)}
          </DialogDescription>
        </DialogHeader>
        <div className="w-full max-w-sm pb-2">
          {!showSentEmail && linkError && (
            <p
              role="alert"
              className="mb-6 rounded-lg bg-destructive/8 p-3 text-center text-sm font-medium text-destructive"
            >
              {linkError === "expired"
                ? t(($) => $.login.linkExpired)
                : t(($) => $.login.linkInvalid)}
            </p>
          )}
          {!showSentEmail && (
            <LoginContent
              watchKey={watchKey}
              email={email}
              handleEmailInputChange={handleEmailInputChange}
              handleSubmit={handleSubmit}
              error={error}
              isPending={isPending}
            />
          )}
          {showSentEmail && <EmailSent />}
        </div>
      </DialogPopup>
    </Dialog>
  );
};
