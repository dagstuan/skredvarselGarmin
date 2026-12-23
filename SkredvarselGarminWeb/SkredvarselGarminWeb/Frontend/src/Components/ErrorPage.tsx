import { isRouteErrorResponse, useRouteError } from "react-router";
import { useTranslation } from "react-i18next";
import { buildLocalizedPath, useCurrentLanguage } from "../paths";
import { Logo } from "./Logo";
import { Button } from "./ui/button";

// Shown for unknown paths and unexpected errors, without the nav and footer.
export default function ErrorPage() {
  const { t } = useTranslation();
  const language = useCurrentLanguage();
  const error = useRouteError();
  const isNotFound = isRouteErrorResponse(error) && error.status === 404;

  if (!isNotFound) {
    console.error(error);
  }

  return (
    <main className="bg-night-sky flex min-h-screen flex-col items-center justify-center gap-6 px-4 text-center text-white">
      <Logo />
      <h1 className="text-4xl font-extrabold tracking-tight sm:text-5xl">
        {t(($) => $.error.title)}
      </h1>
      <p className="max-w-md text-lg text-night-300">
        {isNotFound ? t(($) => $.error.notFound) : t(($) => $.error.unexpected)}
      </p>
      {/* A full page load, in case the error came from the app's state. */}
      <Button
        nativeButton={false}
        variant="accent"
        size="lg"
        render={<a href={buildLocalizedPath(language, "home")} />}
      >
        {t(($) => $.error.backHome)}
      </Button>
    </main>
  );
}
