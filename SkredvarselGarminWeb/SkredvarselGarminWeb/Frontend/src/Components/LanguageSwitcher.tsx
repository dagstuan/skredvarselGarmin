import { useTranslation } from "react-i18next";
import { useLocation, useNavigate } from "react-router";
import { cn } from "@/lib/utils";
import { FlagIcon } from "./Icons/FlagIcon";
import { Button } from "./ui/button";
import {
  Popover,
  PopoverClose,
  PopoverContent,
  PopoverTrigger,
} from "./ui/popover";
import { supportedLanguages, type AppLanguage } from "../i18n/resources";
import {
  buildLocalizedPath,
  hreflangCodes,
  useCurrentLanguage,
  useCurrentRouteKey,
} from "../paths";

const languageLabels: Record<AppLanguage, string> = {
  no: "Norsk",
  en: "English",
  sv: "Svenska",
};

type LanguageSwitcherProps = {
  buttonClassName?: string;
};

export const LanguageSwitcher = ({
  buttonClassName,
}: LanguageSwitcherProps = {}) => {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const location = useLocation();
  const currentLanguage = useCurrentLanguage();
  const currentRouteKey = useCurrentRouteKey();

  return (
    <Popover>
      <PopoverTrigger
        render={
          <Button
            type="button"
            variant="ghost"
            size="default"
            className={cn("h-10 min-w-10 px-3 text-2xl", buttonClassName)}
            aria-label={t(($) => $.languageSwitcher.label)}
            title={languageLabels[currentLanguage]}
          />
        }
      >
        <FlagIcon language={currentLanguage} />
      </PopoverTrigger>
      <PopoverContent
        collisionAvoidance={{ align: "shift" }}
        aria-label={t(($) => $.languageSwitcher.label)}
      >
        {supportedLanguages.map((language) => {
          const isCurrentLanguage = language === currentLanguage;

          return (
            <PopoverClose
              key={language}
              lang={hreflangCodes[language]}
              aria-current={isCurrentLanguage ? "true" : undefined}
              className={cn(
                "flex w-full cursor-pointer items-center gap-3 rounded-lg px-3 py-2 text-left text-sm outline-none transition-colors hover:bg-muted focus-visible:bg-muted",
                isCurrentLanguage && "bg-muted",
              )}
              onClick={() => {
                if (isCurrentLanguage) {
                  return;
                }

                navigate(
                  buildLocalizedPath(language, currentRouteKey, {
                    search: location.search,
                    hash: location.hash,
                  }),
                );
              }}
            >
              <span className="text-lg">
                <FlagIcon language={language} />
              </span>
              <span className="font-medium">{languageLabels[language]}</span>
            </PopoverClose>
          );
        })}
      </PopoverContent>
    </Popover>
  );
};
