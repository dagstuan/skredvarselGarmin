import type { ReactNode } from "react";
import { Trans, useTranslation } from "react-i18next";
import { Link as RouterLink } from "react-router";
import problemsHelpImage from "../../assets/problems_help.png?format=webp&as=meta:width;height;src&imagetools";
import {
  type AppRouteKey,
  useCurrentLanguage,
  usePathForCurrentLanguage,
} from "../../paths";
import { ciqStoreUrl } from "../CiqStoreButton";
import type { FaqTopic } from "./faqTopics";

const linkClass =
  "text-link underline underline-offset-3 hover:text-foreground";

// Trans fills in the children.
const ExternalLink = ({
  href,
  children,
}: {
  href: string;
  children?: ReactNode;
}) => (
  <a
    href={href}
    target="_blank"
    rel="noopener noreferrer"
    className={linkClass}
  >
    {children}
  </a>
);

const PageLink = ({
  routeKey,
  children,
}: {
  routeKey: AppRouteKey;
  children?: ReactNode;
}) => {
  const pathFor = usePathForCurrentLanguage();

  return (
    <RouterLink to={pathFor(routeKey)} className={linkClass}>
      {children}
    </RouterLink>
  );
};

const VippsPricesLink = ({ children }: { children?: ReactNode }) => {
  const language = useCurrentLanguage();

  // Vipps has no Swedish version of this page.
  const path = language === "no" ? "no/priser/logg-inn" : "en/pricing/login";

  return (
    <ExternalLink href={`https://vippsmobilepay.com/${path}`}>
      {children}
    </ExternalLink>
  );
};

const ProblemsHelp = ({ children }: { children?: ReactNode }) => {
  const { t } = useTranslation();

  return (
    <div className="flex flex-col gap-6 sm:flex-row">
      <img
        {...problemsHelpImage}
        alt={t(($) => $.faq.problemsHelpAlt)}
        loading="lazy"
        className="w-full max-w-64 self-start"
      />
      <div>{children}</div>
    </div>
  );
};

const unsupportedWatches = [
  "Fenix 3",
  "Fenix 5",
  "Fenix 5S",
  "Fenix 5X",
  "Fenix 6 (non-pro)",
  "Forerunner 635",
  "Forerunner 935",
  "Forerunner 235 (non-music)",
  "Vivoactive 3",
];

const UnsupportedWatches = () => (
  <ul className="list-inside list-disc">
    {unsupportedWatches.map((name) => (
      <li key={name}>{name}</li>
    ))}
  </ul>
);

// The tags used in the answers (i18n/resources/).
const components = {
  p: <p />,
  ol: <ol className="mb-4 list-inside list-decimal space-y-2" />,
  li: <li />,
  subscribe: <PageLink routeKey="subscribe" />,
  account: <PageLink routeKey="account" />,
  ciq: <ExternalLink href={ciqStoreUrl} />,
  varsom: <ExternalLink href="https://www.varsom.no" />,
  varsomApi: <ExternalLink href="http://api.nve.no/doc/snoeskredvarsel/" />,
  lavinprognoser: <ExternalLink href="https://www.lavinprognoser.se/" />,
  research: (
    <ExternalLink href="https://arc.lib.montana.edu/snow-science/objects/ISSW14_paper_P4.13.pdf" />
  ),
  sourceCode: (
    <ExternalLink href="https://github.com/dagstuan/skredvarselGarmin/" />
  ),
  vippsPrices: <VippsPricesLink />,
  instagram: <ExternalLink href="https://www.instagram.com/dagstuan/" />,
  email: <ExternalLink href="mailto:d.stuan@gmail.com" />,
  problemsHelp: <ProblemsHelp />,
  unsupportedWatches: <UnsupportedWatches />,
};

export const FaqAnswer = ({ topic }: { topic: FaqTopic }) => (
  <Trans i18nKey={($) => $.faq.items[topic].answer} components={components} />
);
