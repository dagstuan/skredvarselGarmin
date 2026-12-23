import { Separator } from "./ui/separator";
import { useTranslation } from "react-i18next";

export const OrDivider = () => {
  const { t } = useTranslation();

  return (
    <div className="flex items-center gap-4 text-sm whitespace-nowrap text-muted-foreground">
      <Separator className="flex-1" />
      {t(($) => $.common.or)}
      <Separator className="flex-1" />
    </div>
  );
};
