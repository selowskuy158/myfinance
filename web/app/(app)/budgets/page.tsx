export const dynamic = "force-dynamic";

import Link from "next/link";

import { BudgetWorkspace } from "@/components/budget-workspace";
import { PageHeader } from "@/components/page-header";
import { getDashboardData } from "@/lib/data";

export default async function BudgetsPage() {
    const data = await getDashboardData();
    const canEdit = !data.isDemoMode;

    return (
        <div className="pb-10">
            <PageHeader
                eyebrow="Budgets"
                title="Budgets that match real life, not wishful thinking."
                description="Give the user an honest pacing view so the AI can recommend corrections early instead of apologizing later."
                action={
                    canEdit ? (
                        <span className="btn-accent inline-flex rounded-full px-5 py-3 text-sm font-semibold">
                            Editing enabled
                        </span>
                    ) : (
                        <Link
                            href="/login"
                            className="btn-accent inline-flex rounded-full px-5 py-3 text-sm font-semibold transition"
                        >
                            Sign in to edit
                        </Link>
                    )
                }
            />

            <BudgetWorkspace
                initialBudgets={data.budgetSummary}
                canEdit={canEdit}
                transactionCategoryTotals={data.transactionCategoryTotals}
                income={data.stats.income}
                monthlySavings={Number(data.user.monthlySavings)}
            />
        </div>
    );
}
