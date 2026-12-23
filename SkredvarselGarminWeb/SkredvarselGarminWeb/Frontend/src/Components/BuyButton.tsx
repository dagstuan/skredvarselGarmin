import type { ReactNode } from "react";
import { Link as RouterLink } from "react-router";
import { usePathForCurrentLanguage } from "../paths";
import { buttonVariants } from "./ui/button";

type BuyButtonProps = {
  size?: "default" | "lg";
  children: ReactNode;
};

// Opens the checkout. Signed-in users are sent on to the account page, where
// they can subscribe and add their watch.
export const BuyButton = ({ size = "lg", children }: BuyButtonProps) => {
  const pathFor = usePathForCurrentLanguage();

  return (
    <RouterLink
      to={pathFor("subscribe")}
      className={buttonVariants({ variant: "accent", size })}
    >
      {children}
    </RouterLink>
  );
};
