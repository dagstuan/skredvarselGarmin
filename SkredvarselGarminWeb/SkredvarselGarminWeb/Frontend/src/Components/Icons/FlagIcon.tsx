import type { ReactNode } from "react";
import type { AppLanguage } from "../../i18n/resources";

// All drawn in the Norwegian flag's 22:16, so they line up in a list.
const flags: Record<AppLanguage, ReactNode> = {
  no: (
    <>
      <path fill="#ba0c2f" d="M0 0h22v16H0z" />
      <path fill="#fff" d="M6 0h4v16H6zM0 6h22v4H0z" />
      <path fill="#00205b" d="M7 0h2v16H7zM0 7h22v2H0z" />
    </>
  ),
  en: (
    <>
      <path fill="#012169" d="M0 0h22v16H0z" />
      <path stroke="#fff" strokeWidth="3.2" d="m0 0 22 16M22 0 0 16" />
      <path
        fill="#c8102e"
        d="m0 0 11 8v1.32L0 1.32zM22 0 11 8V6.68L20.19 0zM22 16 11 8V6.68l11 8zM0 16l11-8v1.32L1.81 16z"
      />
      <path fill="#fff" d="M8.33 0h5.34v16H8.33zM0 5.33h22v5.34H0z" />
      <path fill="#c8102e" d="M9.4 0h3.2v16H9.4zM0 6.4h22v3.2H0z" />
    </>
  ),
  sv: (
    <>
      <path fill="#006aa7" d="M0 0h22v16H0z" />
      <path fill="#fecc02" d="M6 0h3.2v16H6zM0 6.4h22v3.2H0z" />
    </>
  ),
};

// SVG and not flag emojis: Windows has no flag emojis, and shows the letters
// of the country code instead. As wide as the text size. The class must be a
// `size-*` one, or Button sets its own icon size.
export const FlagIcon = ({ language }: { language: AppLanguage }) => (
  <svg viewBox="0 0 22 16" className="size-[1em]" aria-hidden="true">
    {flags[language]}
  </svg>
);
