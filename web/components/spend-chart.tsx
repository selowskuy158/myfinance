import { formatCurrency } from "@/lib/format";

type SpendChartProps = {
    items: Array<{
        category: string;
        spent: number;
    }>;
};

const chartColors = [
    "bg-emerald-500",
    "bg-teal-400",
    "bg-lime-400",
    "bg-cyan-500",
    "bg-amber-400",
    "bg-slate-950"
];

export function SpendChart({ items }: SpendChartProps) {
    const total = items.reduce((sum, item) => sum + item.spent, 0);

    return (
        <div className="space-y-7">
            <div className="progress-shell flex h-4">
                {items.map((item, index) => {
                    const width = total === 0 ? 0 : (item.spent / total) * 100;

                    return (
                        <div
                            key={item.category}
                            className={`progress-fill ${chartColors[index % chartColors.length]}`}
                            style={{ width: `${width}%` }}
                        />
                    );
                })}
            </div>

            <div className="grid gap-4">
                {items.map((item, index) => (
                    <div
                        key={item.category}
                        className="surface-soft flex items-center justify-between rounded-[22px] px-4 py-3.5 text-base leading-7"
                    >
                        <div className="flex items-center gap-3">
                            <span className={`size-3 rounded-full ${chartColors[index % chartColors.length]}`} />
                            <span className="font-medium text-slate-800">{item.category}</span>
                        </div>
                        <div className="text-right">
                            <span className="block font-semibold text-slate-950">{formatCurrency(item.spent)}</span>
                            <span className="text-xs font-medium uppercase tracking-[0.14em] text-slate-500">
                                {total === 0 ? 0 : Math.round((item.spent / total) * 100)}%
                            </span>
                        </div>
                    </div>
                ))}
            </div>
        </div>
    );
}
