export const dynamic = "force-dynamic";

import type { Route } from "next";
import Link from "next/link";
import {
    ArrowDownRight,
    ArrowRight,
    ArrowUpRight,
    BrainCircuit,
    PiggyBank,
    ShieldCheck,
    Sparkles,
    Target
} from "lucide-react";
import type { ReactNode } from "react";

import { BudgetBar } from "@/components/budget-bar";
import { Card } from "@/components/card";
import { PageHeader } from "@/components/page-header";
import { SpendChart } from "@/components/spend-chart";
import { StatCard } from "@/components/stat-card";
import { getDashboardData } from "@/lib/data";
import { formatCompactCurrency, formatCurrency, formatDate, formatPercent } from "@/lib/format";

export default async function DashboardPage() {
    const data = await getDashboardData();
    const hasNoData =
        !data.isDemoMode &&
        data.stats.income === 0 &&
        data.stats.expenses === 0 &&
        data.budgetSummary.length === 0 &&
        data.goalsSummary.length === 0 &&
        data.recentTransactions.length === 0;

    const topSpendCategory = data.spendByCategory
        .filter((item) => item.spent > 0)
        .sort((left, right) => right.spent - left.spent)[0];
    const topBudgetRisk = data.aiBudgeting.table.find((item) => item.status !== "healthy") ?? data.aiBudgeting.table[0];
    const topGoal = data.goalsSummary[0];

    return (
        <div className="pb-10">
            <PageHeader
                eyebrow="Money OS"
                title="Your money, translated into action."
                description="A premium AI-native finance workspace that turns transactions, budgets, and goals into one calm operating view."
                action={
                    <div className="glass-pill inline-flex items-center gap-3 rounded-full px-4 py-3 text-sm font-semibold text-white">
                        <span className="size-2.5 rounded-full bg-emerald-300" />
                        Live AI monitoring
                    </div>
                }
            />

            {data.isDemoMode ? (
                <div className="mb-5 rounded-[26px] border border-emerald-200/80 bg-emerald-50/90 px-5 py-4 text-sm font-medium leading-6 text-emerald-950">
                    This workspace starts empty on purpose. Create an account to save real transactions, live budgets, goals, and AI history.
                </div>
            ) : null}

            {hasNoData ? (
                <Card className="mb-5 overflow-hidden">
                    <div className="grid gap-5 lg:grid-cols-[1.15fr_0.85fr] lg:items-end">
                        <div>
                            <p className="text-sm font-semibold uppercase tracking-[0.18em] text-emerald-600">Fresh workspace</p>
                            <h2 className="mt-3 font-[var(--font-sora)] text-3xl font-semibold tracking-[-0.05em] text-slate-950">
                                Add your first money signal so AI can start working.
                            </h2>
                            <p className="text-muted-strong mt-4 max-w-2xl text-base leading-8">
                                Start with a transaction, a budget target, or a goal. Once real data lands, the dashboard will rank pressure points, show pacing, and recommend the next move.
                            </p>
                        </div>
                        <div className="grid gap-3 sm:grid-cols-3 lg:grid-cols-1 xl:grid-cols-3">
                            <Link href="/transactions/new" className="btn-primary inline-flex items-center justify-center rounded-full px-5 py-3 text-sm font-semibold">
                                Add transaction
                            </Link>
                            <Link href="/budgets" className="btn-accent inline-flex items-center justify-center rounded-full px-5 py-3 text-sm font-semibold">
                                Set budgets
                            </Link>
                            <Link href="/goals" className="btn-accent inline-flex items-center justify-center rounded-full px-5 py-3 text-sm font-semibold">
                                Create goal
                            </Link>
                        </div>
                    </div>
                </Card>
            ) : null}

            <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-4">
                <StatCard
                    label="Monthly income"
                    value={formatCurrency(data.stats.income)}
                    change="Recurring pay and side income flowing in this month."
                    icon={<ArrowDownRight className="size-5 text-emerald-600" />}
                />
                <StatCard
                    label="Monthly spend"
                    value={formatCurrency(data.stats.expenses)}
                    change={
                        topSpendCategory
                            ? `${topSpendCategory.category} is the largest spend bucket right now.`
                            : "Spending signals will appear once transactions land."
                    }
                    icon={<ArrowUpRight className="size-5 text-amber-500" />}
                />
                <StatCard
                    label="Free cash"
                    value={formatCurrency(data.stats.freeCash)}
                    change="Cash remaining after tracked outflows and current spending."
                    icon={<PiggyBank className="size-5 text-cyan-600" />}
                />
                <StatCard
                    label="Savings rate"
                    value={formatPercent(data.stats.savingsRate)}
                    change="AI watches this as the main efficiency signal for the month."
                    icon={<BrainCircuit className="size-5 text-slate-950" />}
                />
            </div>

            <div className="mt-4 grid gap-4 xl:grid-cols-[1.15fr_0.85fr]">
                <Card className="overflow-hidden">
                    <div className="grid gap-4 lg:grid-cols-3">
                        <SignalTile
                            eyebrow="Biggest pressure"
                            title={topBudgetRisk ? topBudgetRisk.category : "No risk yet"}
                            detail={
                                topBudgetRisk
                                    ? `${formatPercent(topBudgetRisk.usage)} of target pace used`
                                    : "Set budgets to unlock pacing alerts."
                            }
                            icon={<Sparkles className="size-4" />}
                        />
                        <SignalTile
                            eyebrow="Budget status"
                            title={data.aiBudgeting.metrics.categoriesNeedingAttention > 0 ? "Needs correction" : "Contained"}
                            detail={`${data.aiBudgeting.metrics.categoriesNeedingAttention} categories need attention`}
                            icon={<ShieldCheck className="size-4" />}
                        />
                        <SignalTile
                            eyebrow="Goal pulse"
                            title={topGoal ? topGoal.title : "No active goal"}
                            detail={
                                topGoal
                                    ? `${formatPercent(topGoal.progress)} funded toward target`
                                    : "Create a goal to give the dashboard a destination."
                            }
                            icon={<Target className="size-4" />}
                        />
                    </div>
                </Card>

                <Card className="panel-dark overflow-hidden border-0">
                    <div className="flex items-start justify-between gap-4">
                        <div>
                            <p className="text-sm font-semibold uppercase tracking-[0.18em] text-emerald-300">AI focus</p>
                            <h2 className="mt-3 font-[var(--font-sora)] text-3xl font-semibold tracking-[-0.05em] text-white">
                                What matters most next
                            </h2>
                        </div>
                        <span className="glass-pill rounded-full px-3 py-1.5 text-xs font-semibold uppercase tracking-[0.16em] text-white/88">
                            Personal CFO
                        </span>
                    </div>
                    <p className="text-on-dark-muted mt-4 max-w-xl text-sm leading-7">
                        The AI layer ranks pressure, opportunity, and pacing so the user knows what to do now instead of reading static finance summaries.
                    </p>
                </Card>
            </div>

            <div className="mt-4 grid gap-4 xl:grid-cols-[1.2fr_0.8fr]">
                <Card className="space-y-6">
                    <div className="flex flex-wrap items-end justify-between gap-3">
                        <div>
                            <p className="text-sm font-semibold uppercase tracking-[0.18em] text-slate-500">Spending intelligence</p>
                            <h2 className="mt-2 font-[var(--font-sora)] text-3xl font-semibold tracking-[-0.05em] text-slate-950">
                                Where the month is moving
                            </h2>
                        </div>
                        <div className="rounded-full bg-slate-950 px-4 py-2 text-sm font-semibold text-white">
                            {formatCompactCurrency(data.stats.expenses)} spent
                        </div>
                    </div>

                    <div className="grid gap-4 lg:grid-cols-[1.1fr_0.9fr]">
                        <div className="rounded-[26px] bg-slate-50/90 p-5">
                            <SpendChart items={data.spendByCategory} />
                        </div>
                        <div className="grid gap-3">
                            <InsightMiniCard
                                label="Largest category"
                                title={topSpendCategory ? topSpendCategory.category : "No spending yet"}
                                detail={
                                    topSpendCategory
                                        ? `${formatCurrency(topSpendCategory.spent)} tracked this month`
                                        : "Recent spending will surface here."
                                }
                            />
                            <InsightMiniCard
                                label="Free cash outlook"
                                title={data.stats.freeCash >= 0 ? "Still positive" : "Under pressure"}
                                detail={`${formatCurrency(data.stats.freeCash)} available after current tracked spend`}
                            />
                            <InsightMiniCard
                                label="Budget pacing"
                                title={topBudgetRisk ? `${topBudgetRisk.category} is setting the pace` : "No pacing signals yet"}
                                detail={
                                    topBudgetRisk
                                        ? `${formatPercent(topBudgetRisk.usage)} used against the current AI target`
                                        : "Create a budget to turn on pacing guidance."
                                }
                            />
                        </div>
                    </div>
                </Card>

                <Card className="space-y-5">
                    <div className="flex flex-col items-start gap-3 sm:flex-row sm:items-end sm:justify-between">
                        <div className="min-w-0">
                            <p className="text-sm font-semibold uppercase tracking-[0.18em] text-slate-500">AI priorities</p>
                            <h2 className="mt-2 max-w-[12ch] font-[var(--font-sora)] text-[2rem] font-semibold leading-[1.02] tracking-[-0.05em] text-slate-950 sm:text-3xl">
                                Decision queue
                            </h2>
                        </div>
                        <Link href="/ai-coach" className="shrink-0 text-sm font-semibold text-emerald-700">
                            Open AI Coach
                        </Link>
                    </div>

                    <div className="space-y-4">
                        {data.user.insights.slice(0, 3).map((insight, index) => (
                            <div key={insight.id} className="ai-reveal rounded-[28px] border border-slate-200/90 bg-slate-50/90 p-5">
                                <div className="flex flex-wrap items-center justify-between gap-3">
                                    <span className="rounded-full bg-slate-950 px-3 py-1 text-xs font-semibold uppercase tracking-[0.14em] text-white">
                                        Priority {insight.priority || index + 1}
                                    </span>
                                    <span className="text-sm font-semibold text-emerald-700">AI recommendation</span>
                                </div>
                                <h3 className="mt-4 text-2xl font-semibold leading-tight tracking-tight text-slate-950">
                                    {insight.title}
                                </h3>
                                <p className="text-muted-strong mt-3 text-sm leading-7">{insight.summary}</p>
                                <div className="mt-4 flex items-center justify-between gap-3">
                                    <span className="text-xs font-semibold uppercase tracking-[0.16em] text-slate-500">Why it matters now</span>
                                    <span className="inline-flex items-center gap-2 text-sm font-semibold text-slate-950">
                                        Act next
                                        <ArrowRight className="size-4" />
                                    </span>
                                </div>
                            </div>
                        ))}
                    </div>
                </Card>
            </div>

            <div className="mt-4 grid gap-4 xl:grid-cols-[1fr_1fr]">
                <Card className="space-y-5">
                    <div className="flex items-end justify-between gap-4">
                        <div>
                            <p className="text-sm font-semibold uppercase tracking-[0.18em] text-slate-500">Budgets</p>
                            <h2 className="mt-2 font-[var(--font-sora)] text-3xl font-semibold tracking-[-0.05em] text-slate-950">
                                Real-time budget pacing
                            </h2>
                        </div>
                        <Link href="/budgets" className="text-sm font-semibold text-emerald-700">
                            Manage budgets
                        </Link>
                    </div>
                    <div className="space-y-4">
                        {data.budgetSummary.length > 0 ? (
                            data.budgetSummary.map((budget) => (
                                <BudgetBar
                                    key={budget.id}
                                    category={budget.category}
                                    spent={budget.spentValue}
                                    allocated={budget.allocatedValue}
                                />
                            ))
                        ) : (
                            <EmptyPanel
                                title="No budget targets yet"
                                description="Create a budget target to unlock pacing bars, AI budget pressure alerts, and live monthly recommendations."
                                href="/budgets"
                                action="Set first budget"
                            />
                        )}
                    </div>
                </Card>

                <Card className="space-y-5">
                    <div className="flex items-end justify-between gap-4">
                        <div>
                            <p className="text-sm font-semibold uppercase tracking-[0.18em] text-slate-500">Recent transactions</p>
                            <h2 className="mt-2 font-[var(--font-sora)] text-3xl font-semibold tracking-[-0.05em] text-slate-950">
                                Latest activity
                            </h2>
                        </div>
                        <Link href="/transactions" className="text-sm font-semibold text-emerald-700">
                            View all
                        </Link>
                    </div>
                    <div className="space-y-3">
                        {data.recentTransactions.length > 0 ? (
                            data.recentTransactions.map((transaction) => (
                                <div key={transaction.id} className="surface-soft flex items-center justify-between rounded-[24px] px-4 py-4">
                                    <div className="min-w-0 pr-4">
                                        <p className="truncate text-base font-semibold text-slate-950">{transaction.name}</p>
                                        <p className="text-muted-strong mt-1 text-sm leading-6">
                                            {transaction.category} • {formatDate(transaction.occurredAt)}
                                        </p>
                                    </div>
                                    <span
                                        className={`shrink-0 text-base font-semibold ${
                                            transaction.type === "INCOME" ? "text-emerald-600" : "text-slate-950"
                                        }`}
                                    >
                                        {transaction.type === "INCOME" ? "+" : "-"}
                                        {formatCurrency(Number(transaction.amount))}
                                    </span>
                                </div>
                            ))
                        ) : (
                            <EmptyPanel
                                title="No transactions yet"
                                description="Transactions are the live signal for AI pacing, spending analysis, and cash flow visibility."
                                href="/transactions/new"
                                action="Add transaction"
                            />
                        )}
                    </div>
                </Card>
            </div>
        </div>
    );
}

function SignalTile({
    eyebrow,
    title,
    detail,
    icon
}: {
    eyebrow: string;
    title: string;
    detail: string;
    icon: ReactNode;
}) {
    return (
        <div className="surface-soft rounded-[26px] p-5">
            <div className="flex items-center justify-between gap-3">
                <p className="text-sm font-semibold uppercase tracking-[0.16em] text-slate-500">{eyebrow}</p>
                <div className="rounded-2xl bg-white p-2 text-emerald-700 shadow-[0_10px_20px_-16px_rgba(15,23,42,0.4)]">{icon}</div>
            </div>
            <p className="mt-4 text-xl font-semibold leading-tight tracking-tight text-slate-950">{title}</p>
            <p className="text-muted-strong mt-2 text-sm leading-7">{detail}</p>
        </div>
    );
}

function InsightMiniCard({ label, title, detail }: { label: string; title: string; detail: string }) {
    return (
        <div className="surface-soft rounded-[24px] p-5">
            <p className="text-sm font-semibold uppercase tracking-[0.16em] text-slate-500">{label}</p>
            <p className="mt-3 text-xl font-semibold leading-tight tracking-tight text-slate-950">{title}</p>
            <p className="text-muted-strong mt-2 text-sm leading-7">{detail}</p>
        </div>
    );
}

function EmptyPanel({ title, description, href, action }: { title: string; description: string; href: Route; action: string }) {
    return (
        <div className="rounded-[26px] border border-dashed border-slate-300 bg-slate-50/80 p-5">
            <p className="text-lg font-semibold text-slate-950">{title}</p>
            <p className="text-muted-strong mt-2 text-sm leading-7">{description}</p>
            <Link href={href} className="mt-4 inline-flex items-center gap-2 text-sm font-semibold text-emerald-700">
                {action}
                <ArrowRight className="size-4" />
            </Link>
        </div>
    );
}
