import { formatCurrency, formatPercent } from "@/lib/format";

type BudgetBarProps = {
    category: string;
    spent: number;
    allocated: number;
};

export function BudgetBar({ category, spent, allocated }: BudgetBarProps) {
    const usage = allocated === 0 ? 0 : Math.min(100, Math.round((spent / allocated) * 100));
    const tone =
        usage >= 100 ? "bg-rose-500" : usage >= 80 ? "bg-amber-500" : "bg-emerald-500";

    return (
        <div className="surface-soft rounded-[26px] p-4">
            <div className="flex items-start justify-between gap-4">
                <div>
                    <p className="text-base font-semibold text-slate-950">{category}</p>
                    <p className="text-muted-strong mt-1 text-sm leading-6">
                        {formatCurrency(spent)} of {formatCurrency(allocated)}
                    </p>
                </div>
                <span className="rounded-full bg-slate-950 px-3 py-1 text-xs font-semibold text-white">
                    {formatPercent(usage)}
                </span>
            </div>
            <div className="mt-4 progress-shell h-2.5">
                <div
                    className={`progress-fill h-full rounded-full ${tone}`}
                    style={{ width: `${usage}%` }}
                />
            </div>
        </div>
    );
}
