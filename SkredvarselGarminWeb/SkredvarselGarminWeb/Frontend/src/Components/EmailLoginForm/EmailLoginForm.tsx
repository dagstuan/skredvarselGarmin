import { Input } from "../ui/input";
import { Button } from "../ui/button";
import { useTranslation } from "react-i18next";

type EmailLoginFormProps = {
  email: string | undefined;
  handleEmailInputChange: (e: React.ChangeEvent<HTMLInputElement>) => void;
  handleSubmit: (e: React.FormEvent<HTMLFormElement>) => void;
  error: string | undefined;
  isLoading: boolean;
};

export const EmailLoginForm = (props: EmailLoginFormProps) => {
  const { t } = useTranslation();
  const { email, handleEmailInputChange, handleSubmit, error, isLoading } =
    props;

  return (
    <form onSubmit={handleSubmit}>
      <div className="space-y-2">
        <Input
          type="email"
          placeholder={t(($) => $.login.emailPlaceholder)}
          value={email}
          onChange={handleEmailInputChange}
          aria-invalid={!!error}
          aria-describedby={error ? "email-error" : undefined}
        />
        {error && (
          <p id="email-error" className="text-sm font-medium text-destructive">
            {error}
          </p>
        )}
      </div>
      <Button
        className="mt-3 h-11 w-full"
        variant="default"
        isLoading={isLoading}
        type="submit"
      >
        {t(($) => $.login.loginWithEmail)}
      </Button>
    </form>
  );
};
