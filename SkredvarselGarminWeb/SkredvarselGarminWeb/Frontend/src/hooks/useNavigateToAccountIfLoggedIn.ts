import { useEffect } from "react";
import { useNavigate } from "react-router";
import { User } from "../types";
import { usePathForCurrentLanguage, watchKeySearch } from "../paths";

export const useNavigateToAccountIfLoggedIn = (
  user: User | null | undefined,
  isLoadingUser: boolean,
  watchKey: string | null,
) => {
  const navigate = useNavigate();
  const pathFor = usePathForCurrentLanguage();

  useEffect(() => {
    if (user && !isLoadingUser) {
      navigate(pathFor("account", { search: watchKeySearch(watchKey) }));
    }
  }, [isLoadingUser, navigate, pathFor, user, watchKey]);
};
