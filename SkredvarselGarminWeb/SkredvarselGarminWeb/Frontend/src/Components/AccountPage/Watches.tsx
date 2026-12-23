import { useEffect, useState } from "react";
import { useTranslation } from "react-i18next";
import {
  isWatchNotFoundError,
  useAddWatch,
  useWatches,
} from "../../hooks/useWatches";
import { Input } from "../ui/input";
import { Button } from "../ui/button";
import { Label } from "../ui/label";
import { Spinner } from "../ui/spinner";
import { Watch } from "./Watch";

export const Watches = () => {
  const { t } = useTranslation();
  const { data: watches, isLoading } = useWatches();
  const addWatch = useAddWatch();

  const [error, setError] = useState<string | undefined>();
  const [key, setKey] = useState("");

  const clearError = () => setError(undefined);

  const handleInputChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    clearError();
    setKey(e.target.value);
  };

  useEffect(() => {
    if (addWatch.isError) {
      setError(
        isWatchNotFoundError(addWatch.error)
          ? t(($) => $.account.watches.notFound)
          : t(($) => $.account.watches.addFailed),
      );
    }
  }, [addWatch.isError, addWatch.error, setError, t]);

  useEffect(() => {
    if (addWatch.isSuccess) {
      setKey("");
    }
  }, [addWatch.isSuccess]);

  const handleAddSubmit = (evt: React.FormEvent<HTMLFormElement>) => {
    evt.preventDefault();

    if (!key) {
      setError(t(($) => $.account.watches.codeRequired));
    } else {
      clearError();
      addWatch.mutate(key);
    }
  };

  const isError = !!error;

  return (
    <div className="flex flex-col gap-4">
      {isLoading ? (
        <div className="flex items-center justify-center">
          <Spinner className="size-5" />
        </div>
      ) : (
        <>
          {!watches || watches.length < 1 ? (
            <p className="text-muted-foreground">
              {t(($) => $.account.watches.none)}
            </p>
          ) : (
            <>
              <ul className="flex list-none flex-col divide-y divide-border rounded-xl ring-1 ring-border">
                {watches.map((w) => (
                  <li key={w.id}>
                    <Watch watch={w} />
                  </li>
                ))}
              </ul>
            </>
          )}
        </>
      )}

      <div className="rounded-xl bg-mist-100 p-4">
        <form onSubmit={handleAddSubmit}>
          <div>
            <Label htmlFor="watch-key" className="mb-2 block">
              {t(($) => $.account.watches.addWatchLabel)}
            </Label>
            <div className="flex gap-2">
              <Input
                id="watch-key"
                autoComplete="off"
                autoCapitalize="characters"
                className="uppercase placeholder:normal-case"
                value={key}
                onChange={handleInputChange}
              />
              <Button
                variant="default"
                type="submit"
                className="h-11"
                isLoading={addWatch.isPending}
              >
                {t(($) => $.account.watches.add)}
              </Button>
            </div>
            {!isError ? (
              <p className="mt-2 text-sm text-muted-foreground">
                {t(($) => $.account.watches.help)}
              </p>
            ) : (
              <p className="mt-2 text-sm font-medium text-destructive">
                {error}
              </p>
            )}
          </div>
        </form>
      </div>
    </div>
  );
};
