"use client";

import { BrainCircuit, Sparkles, TrendingUp } from "lucide-react";
import type { ReactNode } from "react";
import { useMemo, useState } from "react";

import { BudgetManager } from "@/components/budget-manager";
import { Card } from "@/components/card";
import { SpendChart } from "@/components/spend-chart";
import { deriveAIBudgeting, type BudgetSummaryClientItem, type TransactionCategoryClientTotal } from "@/lib/budgeting";
import { formatCurrency, formatPercent } from "@/lib/format";

export function BudgetWorkspace({
    initialBudgets,
    canEdit,
    transactionCategoryTotals,
    income,
    monthlySavings
}: {
    initialBudgets: BudgetSummaryClientItem[];
    canEdit: boolean;
    transactionCategoryTotals: TransactionCategoryClientTotal[];
    income: number;
    monthlySavings: number;
}) {
    const [budgets, setBudgets] = useState(initialBudgets);

    const aiBudgeting = useMemo(
        () =>
            deriveAIBudgeting({
                budgets,
                transactionCategoryTotals,
                income,
                monthlySavings
            }),
        [budgets, transactionCategoryTotals, income, monthlySavings]
    );

    return (
        <div className="space-y-6">
            <BudgetManager
                items={budgets}
                canEdit={canEdit}
                onBudgetSaved={(savedBudget) =>
                    setBudgets((current) => {
                        const existingIndex = current.findIndex((item) => item.id === savedBudget.id || item.category === savedBudget.category);

                        if (existingIndex >= 0) {
                            return current.map((item, index) => (index === existingIndex ? savedBudget : item));
                        }

                        return [...current, savedBudget];
                    })
                }
            />

            <div className="grid gap-4 xl:grid-cols-[1.05fr_0.95fr]">
                <Card className="space-y-6">
                    <div className="flex flex-wrap items-start justify-between gap-4">
                        <div className="max-w-3xl">
                            <p className="text-sm font-semibold uppercase tracking-[0.2em] text-emerald-600">AI budgeting</p>
                            <h2 className="mt-2 font-[var(--font-sora)] text-3xl font-semibold leading-tight tracking-[-0.05em] text-slate-950 sm:text-[2.2rem]">
                                {aiBudgeting.headline}
                            </h2>
                            <p className="text-muted-strong mt-4 text-base leading-8">{aiBudgeting.summary}</p>
                        </div>
                        <span className="rounded-full bg-emerald-100 px-3 py-1.5 text-xs font-semibold uppercase tracking-[0.14em] text-emerald-800">
                            {aiBudgeting.hasBudgetTargets ? "Live after each save" : "Waiting for first budget"}
                        </span>
                    </div>

                    <div className="grid gap-3">
                        <MetricCard label="Tracked spend" value={formatCurrency(aiBudgeting.metrics.trackedSpend)} icon={<TrendingUp className="size-4" />} />
                        <MetricCard label="AI target total" value={formatCurrency(aiBudgeting.metrics.recommendedTotal)} icon={<Sparkles className="size-4" />} />
                        <MetricCard
                            label="Attention needed"
                            value={String(aiBudgeting.metrics.categoriesNeedingAttention)}
                            icon={<BrainCircuit className="size-4" />}
                        />
                        <MetricCard label="Income reference" value={formatCurrency(aiBudgeting.metrics.currentIncome)} icon={<TrendingUp className="size-4" />} />
                    </div>

                    <div className="grid gap-4 lg:grid-cols-[1.05fr_0.95fr]">
                        <div className="surface-soft rounded-[28px] p-5">
                            <p className="text-sm font-semibold uppercase tracking-[0.16em] text-slate-500">Live spend graph</p>
                            <h3 className="mt-2 text-2xl font-semibold leading-tight tracking-tight text-slate-950">
                                Category weight by actual spend
                            </h3>
                            <p className="text-muted-strong mt-2 text-sm leading-7">
                                Categories with either spend or a real budget target stay visible so the user can compare live behavior against plan.
                            </p>
                            <div className="mt-5">
                                <SpendChart items={aiBudgeting.chart} />
                            </div>
                        </div>

                        <div className="surface-soft rounded-[28px] p-5">
                            <p className="text-sm font-semibold uppercase tracking-[0.16em] text-slate-500">AI pacing read</p>
                            <h3 className="mt-2 text-2xl font-semibold leading-tight tracking-tight text-slate-950">
                                What the planner is seeing right now
                            </h3>
                            <div className="mt-5 space-y-3">
                                <PacingRow
                                    label="Tracked categories"
                                    value={`${aiBudgeting.table.length}`}
                                    detail="Budget + spend categories currently being monitored"
                                />
                                <PacingRow
                                    label="Target pressure"
                                    value={
                                        aiBudgeting.table.find((row) => row.status !== "healthy")?.category ?? "Contained"
                                    }
                                    detail="First category the AI would tighten if more spend lands today"
                                />
                                <PacingRow
                                    label="Budget posture"
                                    value={aiBudgeting.hasBudgetTargets ? "Active" : "Standby"}
                                    detail="Advice appears as soon as at least one budget target exists"
                                />
                            </div>
                        </div>
                    </div>
                </Card>

                <Card className="space-y-5">
                    <div>
                        <p className="text-sm font-semibold uppercase tracking-[0.18em] text-slate-500">AI budgeting table</p>
                        <h2 className="mt-2 font-[var(--font-sora)] text-3xl font-semibold tracking-[-0.05em] text-slate-950">
                            Recommended category targets
                        </h2>
                        <p className="text-muted-strong mt-3 text-sm leading-7">
                            AI recommendations combine actual spend, recurring categories, and your current monthly savings posture.
                        </p>
                    </div>

                    <div className="overflow-hidden rounded-[26px] border border-slate-200/90 bg-white/80">
                        <div className="grid grid-cols-[minmax(0,1.55fr)_minmax(86px,0.75fr)_minmax(96px,0.8fr)_minmax(110px,0.85fr)_minmax(90px,0.72fr)] gap-4 bg-slate-50 px-5 py-4 text-xs font-semibold uppercase tracking-[0.18em] text-slate-500">
                            <span>Category</span>
                            <span className="text-right">Spent</span>
                            <span className="text-right">Current</span>
                            <span className="text-right">AI target</span>
                            <span className="text-right">Status</span>
                        </div>

                        <div className="divide-y divide-slate-200/80">
                            {aiBudgeting.table.map((row) => (
                                <div key={row.category} className="px-5 py-5">
                                    <div className="grid grid-cols-[minmax(0,1.55fr)_minmax(86px,0.75fr)_minmax(96px,0.8fr)_minmax(110px,0.85fr)_minmax(90px,0.72fr)] items-start gap-4">
                                        <div className="min-w-0 pr-4">
                                            <p className="text-lg font-semibold leading-7 text-slate-950">{row.category}</p>
                                            <p className="text-muted-strong mt-2 max-w-sm text-sm leading-7">{row.note}</p>
                                        </div>
                                        <p className="pt-1 text-right text-base font-semibold text-slate-950">{formatCurrency(row.spent)}</p>
                                        <p className="text-muted-strong pt-1 text-right text-base">{formatCurrency(row.allocated)}</p>
                                        <p className="pt-1 text-right text-base font-semibold text-emerald-700">{formatCurrency(row.recommended)}</p>
                                        <div className="flex justify-end pt-1">
                                            <span
                                                className={`rounded-full px-3 py-1.5 text-xs font-semibold uppercase tracking-[0.08em] ${
                                                    row.status === "over"
                                                        ? "bg-rose-100 text-rose-700"
                                                        : row.status === "watch"
                                                          ? "bg-amber-100 text-amber-700"
                                                          : "bg-emerald-100 text-emerald-700"
                                                }`}
                                            >
                                                {row.status === "healthy" ? "on track" : row.status}
                                            </span>
                                        </div>
                                    </div>

                                    <div className="mt-4">
                                        <div className="progress-shell h-2.5">
                                            <div
                                                className={`progress-fill h-full rounded-full ${
                                                    row.status === "over"
                                                        ? "bg-rose-500"
                                                        : row.status === "watch"
                                                          ? "bg-amber-500"
                                                          : "bg-emerald-500"
                                                }`}
                                                style={{ width: `${Math.min(100, row.usage)}%` }}
                                            />
                                        </div>
                                        <div className="text-muted-strong mt-3 flex items-center justify-between gap-4 text-sm leading-7">
                                            <span>{formatPercent(row.usage)} of AI target used</span>
                                            <span>
                                                {row.variance >= 0 ? "+" : ""}
                                                {formatCurrency(row.variance)} vs current budget
                                            </span>
                                        </div>
                                    </div>
                                </div>
                            ))}
                        </div>
                    </div>
                </Card>
            </div>

            <Card className="panel-dark overflow-hidden border-0">
                <div className="flex flex-wrap items-start justify-between gap-4">
                    <div className="max-w-3xl">
                        <p className="text-sm font-semibold uppercase tracking-[0.18em] text-emerald-300">Budget advice</p>
                        <h3 className="mt-2 font-[var(--font-sora)] text-3xl font-semibold tracking-[-0.05em] text-white">
                            What the AI wants you to do next
                        </h3>
                        <p className="text-on-dark-muted mt-3 text-sm leading-7">
                            Advice stays blank until a budget exists. Once budgets are active, every save and every new transaction can change the recommendation stream.
                        </p>
                    </div>
                    <span className="glass-pill rounded-full px-3 py-1.5 text-xs font-semibold uppercase tracking-[0.16em] text-white/88">
                        Live CFO layer
                    </span>
                </div>

                {aiBudgeting.hasBudgetTargets ? (
                    <div className="ai-reveal mt-6 grid gap-4 lg:grid-cols-3">
                        {aiBudgeting.advice.map((item) => (
                            <div key={item.title} className="rounded-[26px] border border-white/10 bg-white/6 p-5">
                                <div className="flex items-center justify-between gap-3">
                                    <p className="text-lg font-semibold leading-8 text-white">{item.title}</p>
                                    <span
                                        className={`rounded-full px-3 py-1 text-xs font-semibold uppercase tracking-[0.12em] ${
                                            item.emphasis === "over"
                                                ? "bg-rose-400/20 text-rose-200"
                                                : item.emphasis === "watch"
                                                  ? "bg-amber-300/20 text-amber-200"
                                                  : "bg-emerald-400/20 text-emerald-200"
                                        }`}
                                    >
                                        {item.emphasis}
                                    </span>
                                </div>
                                <p className="text-on-dark-muted mt-4 text-sm leading-7">{item.detail}</p>
                            </div>
                        ))}
                    </div>
                ) : (
                    <div className="mt-6 rounded-[26px] border border-dashed border-white/14 bg-white/5 p-6">
                        <p className="text-lg font-semibold leading-8 text-white">AI advice:</p>
                        <p className="text-on-dark-muted mt-3 text-sm leading-7">
                            This box stays reserved until at least one budget target exists. As soon as a budget is saved, the AI layer will start showing pacing warnings, target corrections, and next-best actions.
                        </p>
                    </div>
                )}
            </Card>
        </div>
    );
}

function MetricCard({ label, value, icon }: { label: string; value: string; icon: ReactNode }) {
    return (
        <div className="surface-soft rounded-[24px] px-5 py-5">
            <div className="flex items-start justify-between gap-3">
                <p className="max-w-[16ch] text-sm font-semibold uppercase tracking-[0.14em] text-slate-500">{label}</p>
                <div className="rounded-2xl bg-white p-2 text-emerald-700 shadow-[0_10px_24px_-18px_rgba(15,23,42,0.42)]">
                    {icon}
                </div>
            </div>
            <p className="kpi-value mt-4 break-words text-[2rem] font-semibold leading-none tracking-[-0.05em] text-slate-950 sm:text-[2.4rem]">
                {value}
            </p>
        </div>
    );
}

function PacingRow({ label, value, detail }: { label: string; value: string; detail: string }) {
    return (
        <div className="rounded-[22px] bg-white/70 px-4 py-4">
            <div className="flex items-start justify-between gap-4">
                <div>
                    <p className="text-sm font-semibold uppercase tracking-[0.14em] text-slate-500">{label}</p>
                    <p className="mt-2 text-xl font-semibold leading-tight tracking-tight text-slate-950">{value}</p>
                </div>
            </div>
            <p className="text-muted-strong mt-3 text-sm leading-7">{detail}</p>
        </div>
    );
}
