type BudgetSummaryItem = {
    id: string;
    userId: string;
    category: string;
    allocatedValue: number;
    spentValue: number;
    usage: number;
    month: string;
    createdAt: string;
    updatedAt: string;
};

type TransactionCategoryTotal = {
    category: string;
    spent: number;
};

const recurringCategories = new Set(["Housing", "Subscriptions", "Utilities"]);
const defaultBudgetCategories = ["Housing", "Groceries", "Dining", "Subscriptions", "Utilities", "Travel", "Savings"];

export function deriveAIBudgeting({
    budgets,
    transactionCategoryTotals,
    income,
    monthlySavings
}: {
    budgets: BudgetSummaryItem[];
    transactionCategoryTotals: TransactionCategoryTotal[];
    income: number;
    monthlySavings: number;
}) {
    const transactionSpendByCategory = transactionCategoryTotals.reduce<Record<string, number>>((accumulator, item) => {
        accumulator[item.category] = item.spent;
        return accumulator;
    }, {});

    const budgetByCategory = budgets.reduce<Record<string, { allocated: number; spent: number }>>((accumulator, budget) => {
        accumulator[budget.category] = {
            allocated: budget.allocatedValue,
            spent: budget.spentValue
        };
        return accumulator;
    }, {});

    const budgetCategories = new Set([
        ...defaultBudgetCategories,
        ...Object.keys(transactionSpendByCategory),
        ...budgets.map((budget) => budget.category)
    ]);

    const categoryRows = [...budgetCategories]
        .filter((category) => category !== "Income" && category !== "Side Income")
        .map((category) => {
            const spent = transactionSpendByCategory[category] ?? budgetByCategory[category]?.spent ?? 0;
            const allocated = budgetByCategory[category]?.allocated ?? 0;
            const isRecurring = recurringCategories.has(category);
            const recommended = Math.round(
                Math.max(
                    allocated,
                    spent,
                    isRecurring ? spent * 1.06 : spent * 1.15 + (spent === 0 ? 80 : 0),
                    category === "Savings" ? monthlySavings : 0
                )
            );
            const variance = recommended - allocated;
            const usage = recommended === 0 ? 0 : (spent / recommended) * 100;
            const status =
                usage >= 100
                    ? ("over" as const)
                    : usage >= 80
                      ? ("watch" as const)
                      : ("healthy" as const);

            return {
                category,
                spent,
                allocated,
                recommended,
                variance,
                usage,
                recurring: isRecurring,
                status,
                note:
                    status === "over"
                        ? "Current spend already exceeds the AI target."
                        : status === "watch"
                          ? "This category is pacing hot and may need a tighter ceiling."
                          : "Spending is currently inside a healthy range."
            };
        })
        .sort((left, right) => right.spent - left.spent);

    const recommendedTotal = categoryRows.reduce((sum, row) => sum + row.recommended, 0);
    const totalTrackedSpend = categoryRows.reduce((sum, row) => sum + row.spent, 0);
    const watchCategories = categoryRows.filter((row) => row.status !== "healthy");
    const topPressure = categoryRows[0];
    const hasBudgetTargets = budgets.some((budget) => budget.allocatedValue > 0);

    return {
        hasBudgetTargets,
        headline:
            hasBudgetTargets && topPressure && topPressure.spent > 0
                ? `${topPressure.category} is your biggest live budget pressure right now.`
                : hasBudgetTargets
                  ? "Your budget plan is active and updating in real time."
                  : "Set at least one budget target to unlock live AI advice.",
        summary:
            hasBudgetTargets && totalTrackedSpend > 0
                ? "AI budget targets are recalculated from your latest transactions, current allocations, and recurring commitments."
                : hasBudgetTargets
                  ? "Your current budget targets are ready. New transactions will immediately update pacing and recommendations."
                  : "This panel stays reserved for live AI advice. Add a budget target first, then new transactions will keep the advice updated automatically.",
        metrics: {
            trackedSpend: totalTrackedSpend,
            recommendedTotal,
            categoriesNeedingAttention: watchCategories.length,
            currentIncome: income
        },
        chart: categoryRows
            .filter((row) => row.spent > 0 || row.allocated > 0 || row.recommended > 0)
            .sort((left, right) => Math.max(right.spent, right.allocated) - Math.max(left.spent, left.allocated))
            .slice(0, 6)
            .map((row) => ({
                category: row.category,
                spent: row.spent
            })),
        table: categoryRows,
        advice: hasBudgetTargets
            ? [
                  topPressure
                      ? {
                            title: `Control ${topPressure.category.toLowerCase()} before month-end drift compounds`,
                            detail: `Live spend is ${Math.round(topPressure.usage)}% of the AI target, with ${Math.abs(
                                topPressure.variance
                            ) > 0 ? `$${Math.abs(topPressure.variance).toLocaleString()}` : "$0"} of budget gap versus the recommended ceiling.`,
                            emphasis: topPressure.status
                        }
                      : {
                            title: "Start feeding the planner with transactions",
                            detail: "The AI planner will create tighter category targets once there is real spending history to work from.",
                            emphasis: "healthy" as const
                        },
                  {
                      title: "Budgets now react to each new transaction",
                      detail: "Every transaction updates category pacing, recommended ceilings, and the risk flags below without any manual recalculation.",
                      emphasis: "healthy" as const
                  },
                  {
                      title: watchCategories.length > 0 ? "Review watch categories twice this week" : "No urgent category corrections right now",
                      detail:
                          watchCategories.length > 0
                              ? `${watchCategories.map((category) => category.category).slice(0, 3).join(", ")} should be checked before more discretionary spend lands.`
                              : "Current spending is contained; you can use the editor to set clearer targets for the next month.",
                      emphasis: watchCategories.length > 0 ? ("watch" as const) : ("healthy" as const)
                  }
              ]
            : []
    };
}

export type DerivedAIBudgeting = ReturnType<typeof deriveAIBudgeting>;
export type BudgetSummaryClientItem = BudgetSummaryItem;
export type TransactionCategoryClientTotal = TransactionCategoryTotal;
