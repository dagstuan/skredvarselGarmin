import type { ReactNode } from "react";

export const AccountSection = ({
  title,
  children,
}: {
  title: string;
  children: ReactNode;
}) => (
  <section className="flex flex-col gap-3 rounded-2xl bg-card p-5 shadow-xs ring-1 ring-border">
    <h3 className="text-lg font-bold">{title}</h3>
    {children}
  </section>
);
