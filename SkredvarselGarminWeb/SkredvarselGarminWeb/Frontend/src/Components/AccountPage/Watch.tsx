import { Trash2Icon, WatchIcon } from "lucide-react";
import { useTranslation } from "react-i18next";
import { useRemoveWatch } from "../../hooks/useWatches";
import { Watch as WatchType } from "../../types";
import { Button } from "../ui/button";

export type WatchProps = {
  watch: WatchType;
};

export const Watch = ({ watch: { name, id } }: WatchProps) => {
  const { t } = useTranslation();
  const removeWatch = useRemoveWatch();

  return (
    <div className="flex items-center gap-3 py-2 pr-2 pl-3">
      <span className="flex size-9 items-center justify-center rounded-full bg-muted text-night-700 dark:text-night-300">
        <WatchIcon className="size-5" aria-hidden="true" />
      </span>
      <p className="flex-1 font-semibold">{name}</p>
      <Button
        variant="destructive"
        size="icon"
        onClick={() => removeWatch.mutate(id)}
        aria-label={t(($) => $.account.watches.deleteAriaLabel, { name })}
      >
        <Trash2Icon />
      </Button>
    </div>
  );
};
