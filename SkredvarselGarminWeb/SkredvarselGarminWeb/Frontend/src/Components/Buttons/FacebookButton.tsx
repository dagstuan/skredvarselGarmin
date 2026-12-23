import { buttonVariants } from "../ui/button";
import { SiFacebook } from "react-icons/si";
import { cn } from "../../lib/utils";
import { useTranslation } from "react-i18next";

type FacebookButtonProps = {
  link: string;
  className?: string;
};

export const FacebookButton = ({ link, className }: FacebookButtonProps) => {
  const { t } = useTranslation();

  return (
    <a
      href={link}
      className={cn(
        buttonVariants(),
        "h-11 bg-facebook-500 text-white hover:bg-facebook-600",
        className,
      )}
    >
      <SiFacebook className="size-5" />
      <span>{t(($) => $.buttons.facebook.login)}</span>
    </a>
  );
};
