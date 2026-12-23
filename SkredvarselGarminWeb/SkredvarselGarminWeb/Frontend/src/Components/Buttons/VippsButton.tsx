import { cn } from "../../lib/utils";
import { VippsIcon } from "../Icons/VippsIcon";
import { buttonVariants } from "../ui/button";

type VippsButtonProps = {
  text: string;
  link: string;
};

export const VippsButton = ({ text, link }: VippsButtonProps) => (
  <a
    href={link}
    className={cn(
      buttonVariants({ size: "lg" }),
      "w-full bg-vipps-500 text-white hover:bg-vipps-600",
    )}
  >
    <span className="leading-none">{text}</span>
    <VippsIcon
      role="img"
      title="Vipps"
      className="size-auto h-4 w-14 translate-y-0.5"
    />
  </a>
);
