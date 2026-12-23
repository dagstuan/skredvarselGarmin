import type { ReactNode } from "react";

export const AccountSection = ({
  title,
  badge,
  children,
}: {
  title: string;
  badge?: ReactNode;
  children: ReactNode;
}) => (
  <section className="flex flex-col gap-3 rounded-2xl bg-card p-5 shadow-xs ring-1 ring-border">
    <div className="flex items-center justify-between gap-3">
      <h3 className="text-lg font-bold">{title}</h3>
      {badge}
    </div>
    {children}
  </section>
);
