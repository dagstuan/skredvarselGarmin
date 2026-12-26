import type { ReactNode } from "react";
import { useTranslation } from "react-i18next";
import { Link as RouterLink } from "react-router";
import { useCurrentLanguage, usePathForCurrentLanguage } from "../paths";
import { getSisterSites } from "../site";
import { Logo } from "./Logo";
import { ThemeSwitcher } from "./ThemeSwitcher";

const linkClass = "hover:text-white hover:underline";

const Column = ({
  heading,
  children,
}: {
  heading: string;
  children: ReactNode;
}) => (
  <div>
    <h2 className="text-sm font-bold tracking-wider text-white uppercase">
      {heading}
    </h2>
    <ul className="mt-4 flex flex-col gap-2.5">{children}</ul>
  </div>
);

const ExternalLink = ({
  href,
  children,
}: {
  href: string;
  children: ReactNode;
}) => (
  <li>
    <a href={href} className={linkClass}>
      {children}
    </a>
  </li>
);

export const Footer = () => {
  const { t } = useTranslation();
  const language = useCurrentLanguage();
  const pathFor = usePathForCurrentLanguage();

  return (
    <footer className="bg-night-950 text-night-300">
      <div className="mx-auto grid w-full max-w-6xl gap-10 px-4 pt-14 pb-10 sm:grid-cols-2 sm:px-6 lg:grid-cols-[1.4fr_1fr_1.3fr_1fr]">
        <div className="flex flex-col items-start gap-4">
          <span className="text-white">
            <Logo />
          </span>
          <p className="max-w-xs">{t(($) => $.footer.tagline)}</p>
          <p>{t(($) => $.footer.owner)}</p>
          <ul className="flex gap-4">
            <ExternalLink href="https://www.instagram.com/skredvarselgarmin/">
              Instagram
            </ExternalLink>
            <ExternalLink href="https://github.com/dagstuan/">
              GitHub
            </ExternalLink>
          </ul>
          <ThemeSwitcher />
        </div>

        <Column heading={t(($) => $.footer.pagesHeading)}>
          {(["faq", "salesConditions", "privacy"] as const).map((routeKey) => (
            <li key={routeKey}>
              <RouterLink to={pathFor(routeKey)} className={linkClass}>
                {t(($) => $.footer[routeKey])}
              </RouterLink>
            </li>
          ))}
        </Column>

        <Column heading={t(($) => $.footer.sourcesHeading)}>
          <ExternalLink href="https://www.varsom.no">
            {t(($) => $.footer.varsom)}
          </ExternalLink>
          <ExternalLink href="https://www.lavinprognoser.se/">
            {t(($) => $.footer.lavinprognoser)}
          </ExternalLink>
          <ExternalLink href="https://www.avalanches.org/">
            {t(($) => $.footer.icons)}
          </ExternalLink>
          <ExternalLink href="https://github.com/dagstuan/skredvarselGarmin/">
            {t(($) => $.footer.sourceCode)}
          </ExternalLink>
          <ExternalLink href="/frontend-licenses.txt">
            {t(($) => $.footer.softwareLicenses)}
          </ExternalLink>
          <ExternalLink href="/additional-licenses.txt">
            {t(($) => $.footer.additionalLicenses)}
          </ExternalLink>
        </Column>

        <Column heading={t(($) => $.frontPage.sisterSites.title)}>
          {getSisterSites(language).map(({ key, name, url }) => (
            <ExternalLink key={key} href={url}>
              {name}
            </ExternalLink>
          ))}
        </Column>
      </div>
      <div className="mx-auto flex w-full max-w-6xl flex-col gap-2 border-t border-white/10 px-4 py-8 text-xs leading-relaxed sm:px-6">
        <p>{t(($) => $.footer.disclaimer)}</p>
        <p>{t(($) => $.footer.madeBy)}</p>
      </div>
    </footer>
  );
};
