import { Link as RouterLink } from "react-router";
import { useTranslation } from "react-i18next";
import { FacebookButton } from "../Buttons/FacebookButton";
import { GoogleButton } from "../Buttons/GoogleButton";
import { OrDivider } from "../OrDivider";
import { EmailLoginForm } from "../EmailLoginForm/EmailLoginForm";
import { usePathForCurrentLanguage, watchKeySearch } from "../../paths";

type LoginContentProps = {
  watchKey: string | null;
  email: string | undefined;
  handleEmailInputChange: (e: React.ChangeEvent<HTMLInputElement>) => void;
  handleSubmit: (e: React.FormEvent<HTMLFormElement>) => void;
  error: string | undefined;
  isPending: boolean;
};

export const LoginContent = (props: LoginContentProps) => {
  const { t } = useTranslation();
  const pathFor = usePathForCurrentLanguage();
  const {
    watchKey,
    email,
    handleEmailInputChange,
    handleSubmit,
    error,
    isPending: isLoading,
  } = props;
  const returnUrl = encodeURIComponent(
    pathFor("account", { search: watchKeySearch(watchKey) }),
  );

  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-col gap-4">
        <GoogleButton
          className="w-full"
          link={`/google-login?returnUrl=${returnUrl}`}
        />
        <FacebookButton
          className="w-full"
          link={`/facebook-login?returnUrl=${returnUrl}`}
        />
      </div>
      <OrDivider />
      <EmailLoginForm
        email={email}
        handleEmailInputChange={handleEmailInputChange}
        handleSubmit={handleSubmit}
        error={error}
        isLoading={isLoading}
      />
      <div className="flex justify-center">
        <RouterLink
          to={pathFor("faq", { hash: "vippslogin" })}
          className="text-sm font-semibold text-link hover:underline"
        >
          {t(($) => $.login.whyNoVippsLogin)}
        </RouterLink>
      </div>
    </div>
  );
};
