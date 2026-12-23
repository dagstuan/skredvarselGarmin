import type { ReactNode } from "react";
import { cn } from "../lib/utils";

// Text pages (FAQ, terms, privacy, admin): a dark band with the title, and
// the content below it. The nav floats over the top of the band; the top
// padding makes room for it.
export const PageLayout = ({
  title,
  intro,
  children,
  className,
}: {
  title: string;
  intro?: ReactNode;
  children: ReactNode;
  className?: string;
}) => (
  <>
    <div className="bg-night-sky text-white">
      <div className="mx-auto w-full max-w-3xl px-4 pt-28 pb-14 sm:px-6 sm:pt-33 sm:pb-20">
        <h1 className="text-4xl font-extrabold tracking-tight sm:text-5xl">
          {title}
        </h1>
        {intro && (
          <div className="mt-5 text-lg leading-relaxed text-night-300 sm:text-xl">
            {intro}
          </div>
        )}
      </div>
    </div>
    <div
      className={cn(
        "mx-auto w-full max-w-3xl px-4 py-12 sm:px-6 sm:py-16",
        className,
      )}
    >
      {children}
    </div>
  </>
);

// A titled section on a text page.
export const PageSection = ({
  title,
  children,
}: {
  title: string;
  children: ReactNode;
}) => (
  <section className="flex flex-col gap-4 leading-relaxed text-foreground/85">
    <h2 className="text-2xl font-bold tracking-tight text-foreground">
      {title}
    </h2>
    {children}
  </section>
);
