import { buttonVariants } from "../ui/button";
import { FcGoogle } from "react-icons/fc";
import { cn } from "../../lib/utils";
import { useTranslation } from "react-i18next";

type GoogleButtonProps = {
  link: string;
  className?: string;
};

export const GoogleButton = ({ link, className }: GoogleButtonProps) => {
  const { t } = useTranslation();

  return (
    <a
      href={link}
      className={cn(buttonVariants({ variant: "outline" }), "h-11", className)}
    >
      <FcGoogle className="size-5" />
      <span>{t(($) => $.buttons.google.login)}</span>
    </a>
  );
};
