import { useTranslation } from "react-i18next";
import { cn } from "../lib/utils";

import ciqLogo from "../assets/ciq_logo.png?w=80&format=webp&as=meta:width;height;src&imagetools";

export const ciqStoreUrl =
  "https://apps.garmin.com/en-US/apps/35174bf3-b1da-4391-9426-70bcb210c292";

type CiqStoreButtonProps = {
  className?: string;
};

// As tall as the large buttons (ui/button.tsx), which it stands next to.
export const CiqStoreButton = ({ className }: CiqStoreButtonProps) => {
  const { t } = useTranslation();

  return (
    <a
      target="_blank"
      rel="noopener noreferrer"
      href={ciqStoreUrl}
      className={cn(
        "inline-flex h-12 w-max items-center gap-2.5 rounded-full bg-white pr-6 pl-2 text-night-900 shadow-lg shadow-night-950/20 ring-1 ring-night-900/10 transition hover:-translate-y-px hover:shadow-xl focus-visible:ring-4 focus-visible:ring-ring/40 focus-visible:outline-none",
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
