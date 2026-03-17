import { ReactNode } from "react";

import { Card } from "@/components/card";

type StatCardProps = {
    label: string;
    value: string;
    change?: string;
    icon?: ReactNode;
};

export function StatCard({ label, value, change, icon }: StatCardProps) {
    return (
        <Card className="group relative overflow-hidden">
            <div className="absolute inset-x-0 top-0 h-24 bg-[radial-gradient(circle_at_top,rgba(52,211,153,0.18),transparent_72%)] opacity-70" />
            <div className="relative space-y-5">
                <div className="flex items-center justify-between gap-3">
                    <div>
                        <p className="text-sm font-semibold uppercase tracking-[0.16em] text-slate-500">{label}</p>
                    </div>
                    {icon ? (
                        <div className="rounded-2xl border border-emerald-100 bg-emerald-50/80 p-2.5 text-slate-950 shadow-[inset_0_1px_0_rgba(255,255,255,0.9)]">
                            {icon}
                        </div>
                    ) : null}
                </div>
                <div className="space-y-2">
                    <p className="kpi-value text-4xl font-semibold text-slate-950 sm:text-[2.7rem]">{value}</p>
                    {change ? <p className="text-muted-strong max-w-[18rem] text-sm leading-6">{change}</p> : null}
                </div>
            </div>
        </Card>
    );
}
