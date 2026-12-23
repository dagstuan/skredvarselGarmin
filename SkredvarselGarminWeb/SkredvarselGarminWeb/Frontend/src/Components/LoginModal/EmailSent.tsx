import { MailCheckIcon } from "lucide-react";
import { useTranslation } from "react-i18next";

// Shown after a sign-in link was sent.
export const EmailSent = () => {
  const { t } = useTranslation();

  return (
    <div className="flex flex-col items-center gap-5 py-4 text-center">
      <span className="flex size-24 items-center justify-center rounded-full bg-success/12 text-success">
        <MailCheckIcon className="size-12" aria-hidden="true" />
      </span>
      <p className="text-lg">{t(($) => $.common.checkInbox)}</p>
    </div>
  );
};
