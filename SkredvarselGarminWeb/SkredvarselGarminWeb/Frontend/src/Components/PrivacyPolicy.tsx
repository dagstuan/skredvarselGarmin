import { useTranslation } from "react-i18next";
import { PageLayout, PageSection } from "./PageLayout";

const linkClass = "font-semibold text-link underline hover:no-underline";

export const PrivacyPolicy = () => {
  const { t } = useTranslation();

  return (
    <PageLayout
      title={t(($) => $.privacy.title)}
      intro={<p>{t(($) => $.privacy.intro)}</p>}
      className="flex flex-col gap-10"
    >
      <PageSection title={t(($) => $.privacy.about.title)}>
        <p>{t(($) => $.privacy.about.paragraph1)}</p>
        <p>{t(($) => $.privacy.about.contactIntro)}</p>
        <ul className="list-inside list-disc">
          <li>
            {t(($) => $.privacy.about.addressLabel)}:{" "}
            {t(($) => $.privacy.about.addressValue)}
          </li>
          <li>
            {t(($) => $.privacy.about.orgNumberLabel)}:{" "}
            {t(($) => $.privacy.about.orgNumberValue)}
          </li>
        </ul>
      </PageSection>

      <PageSection title={t(($) => $.privacy.personalData.title)}>
        <p>{t(($) => $.privacy.personalData.paragraph)}</p>
      </PageSection>

      <PageSection title={t(($) => $.privacy.collectedInfo.title)}>
        <p>{t(($) => $.privacy.collectedInfo.paragraph)}</p>
      </PageSection>

      <PageSection title={t(($) => $.privacy.statistics.title)}>
        <p>{t(($) => $.privacy.statistics.paragraph1)}</p>
        <p>{t(($) => $.privacy.statistics.paragraph2)}</p>
      </PageSection>

      <PageSection title={t(($) => $.privacy.cookies.title)}>
        <p>{t(($) => $.privacy.cookies.paragraph1)}</p>
        <p>{t(($) => $.privacy.cookies.paragraph2)}</p>
        <p>{t(($) => $.privacy.cookies.paragraph3)}</p>
        <p>{t(($) => $.privacy.cookies.theme)}</p>
      </PageSection>

      <PageSection title={t(($) => $.privacy.cookieTypes.title)}>
        <p>{t(($) => $.privacy.cookieTypes.intro)}</p>
        <h3 className="text-lg font-bold text-foreground">
          {t(($) => $.privacy.cookieTypes.paymentTitle)}
        </h3>
        <ul className="list-inside list-disc">
          <li>{t(($) => $.privacy.cookieTypes.vippsProvider)}</li>
          <li>
            {t(($) => $.privacy.cookieTypes.vippsPolicyPrefix)}
            <a
              className={linkClass}
              href="https://www.vipps.no/vilkar/cookie-og-personvern/"
            >
              {t(($) => $.privacy.cookieTypes.vippsPolicyLabel)}
            </a>
          </li>
          <li>{t(($) => $.privacy.cookieTypes.stripeProvider)}</li>
          <li>
            {t(($) => $.privacy.cookieTypes.stripePolicyPrefix)}
            <a className={linkClass} href="https://stripe.com/privacy">
              {t(($) => $.privacy.cookieTypes.stripePolicyLabel)}
            </a>
          </li>
        </ul>
      </PageSection>

      <PageSection title={t(($) => $.privacy.deletionRequest.title)}>
        <p>
          {t(($) => $.privacy.deletionRequest.paragraphBefore)}
          <a href="mailto:d.stuan@gmail.com" className={linkClass}>
            d.stuan@gmail.com
          </a>
          {t(($) => $.privacy.deletionRequest.paragraphAfter)}
        </p>
      </PageSection>
    </PageLayout>
  );
};
