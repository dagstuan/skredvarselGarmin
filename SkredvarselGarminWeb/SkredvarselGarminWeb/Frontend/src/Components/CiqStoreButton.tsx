import { useTranslation } from "react-i18next";
import { cn } from "../lib/utils";
import { buttonVariants } from "./ui/button";

import ciqLogo from "../assets/ciq_logo.png?w=80&format=webp&as=meta:width;height;src&imagetools";

export const ciqStoreUrl =
  "https://apps.garmin.com/en-US/apps/35174bf3-b1da-4391-9426-70bcb210c292";

type CiqStoreButtonProps = {
  className?: string;
};

export const CiqStoreButton = ({ className }: CiqStoreButtonProps) => {
  const { t } = useTranslation();

  return (
    <a
      target="_blank"
      rel="noopener noreferrer"
      href={ciqStoreUrl}
      className={cn(
        buttonVariants({ variant: "outline", size: "lg" }),
        "border-night-900/10 dark:border-white/15 pl-2 text-foreground shadow-sm",
        className,
      )}
    >
      <img
        className="size-8 shrink-0 rounded-full bg-night-900 object-contain p-1"
        src={ciqLogo.src}
        width={ciqLogo.width}
        height={ciqLogo.height}
        alt=""
      />
      <span className="flex flex-col gap-0.5 text-left">
        <span className="text-xs leading-none font-medium text-muted-foreground">
          {t(($) => $.ciqStore.downloadOn)}
        </span>
        <span className="text-base leading-none font-bold">
          Connect IQ Store
        </span>
      </span>
    </a>
  );
};
