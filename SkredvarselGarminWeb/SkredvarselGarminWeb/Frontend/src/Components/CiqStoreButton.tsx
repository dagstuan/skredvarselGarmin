import { useTranslation } from "react-i18next";
import { cn } from "../lib/utils";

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
        "inline-flex h-14 w-max items-center gap-3 rounded-full bg-white py-2 pr-6 pl-3 text-night-900 shadow-lg shadow-night-950/20 ring-1 ring-night-900/10 transition hover:-translate-y-px hover:shadow-xl focus-visible:ring-4 focus-visible:ring-ring/40 focus-visible:outline-none",
        className,
      )}
    >
      <img
        className="size-9 shrink-0 rounded-full bg-night-900 object-contain p-1"
        src={ciqLogo.src}
        width={ciqLogo.width}
        height={ciqLogo.height}
        alt=""
      />
      <span className="flex flex-col gap-0.5 text-left">
        <span className="text-xs leading-none font-medium text-night-500">
          {t(($) => $.ciqStore.downloadOn)}
        </span>
        <span className="text-base leading-none font-bold">
          Connect IQ Store
        </span>
      </span>
    </a>
  );
};
