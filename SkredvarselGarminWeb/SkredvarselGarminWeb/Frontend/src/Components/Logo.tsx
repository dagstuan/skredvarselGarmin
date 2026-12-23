import { useTranslation } from "react-i18next";

export const Logo = () => {
  const { t } = useTranslation();
  const [first, ...rest] = t(($) => $.nav.title).split(" ");

  return (
    <span className="flex min-w-0 items-center gap-2.5">
      <img
        className="size-9 rounded-[28%] bg-white p-1"
        src="/avalanche_icon.svg"
        width={36}
        height={36}
        alt=""
      />
      {/* On phones, on two lines: "Skredvarsel" and "for Garmin". */}
      <span className="max-w-24 text-[15px] leading-tight font-extrabold tracking-tight sm:max-w-none sm:text-lg">
        {first} <span className="whitespace-nowrap">{rest.join(" ")}</span>
      </span>
    </span>
  );
};
