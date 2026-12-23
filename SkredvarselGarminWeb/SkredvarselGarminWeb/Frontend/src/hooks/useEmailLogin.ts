import { useMutation } from "@tanstack/react-query";
import { useState } from "react";
import { useTranslation } from "react-i18next";
import { api } from "../api";
import { usePathForCurrentLanguage, watchKeySearch } from "../paths";

export const useEmailLogin = (watchKey: string | null) => {
  const { t } = useTranslation();
  const pathFor = usePathForCurrentLanguage();
  const [showSentEmail, setShowSentEmail] = useState(false);

  const [email, setEmail] = useState<string | undefined>(undefined);
  const handleEmailInputChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const value = e.target.value;
    if (value !== undefined && value !== null) {
      setEmail(value);
    }
  };
  const [error, setError] = useState<string | undefined>();

  const { mutate, isPending } = useMutation({
    mutationFn: (email: string) =>
      api.post("/email-login-send", null, {
        params: {
          email,
          returnUrl: pathFor("account", { search: watchKeySearch(watchKey) }),
        },
      }),
    onSuccess: () => {
      setShowSentEmail(true);
    },
  });

  const handleSubmit = (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();

    if (!email) {
      setError(t(($) => $.login.emailRequired));
    } else {
      mutate(email);
    }
  };

  return {
    email,
    handleEmailInputChange,
    error,
    isPending,
    handleSubmit,
    showSentEmail,
  };
};
