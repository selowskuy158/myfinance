import { TransactionType } from "@prisma/client";

import {
    deriveTransactionCategoryTotals,
    getMonthlyBudgets,
    getMonthlyTransactions,
    recurringBudgetCategories,
    resolveMonthlyIncome
} from "@/lib/finance";
import { AIContext } from "@/lib/ai/types";
import { getPrimaryUser } from "@/lib/data";

export async function buildAIContext(): Promise<AIContext> {
    const user = await getPrimaryUser();

    const monthlyTransactions = getMonthlyTransactions(user.transactions);
    const monthlyBudgets = getMonthlyBudgets(user.budgets);
    const transactionIncome = monthlyTransactions
        .filter((transaction) => transaction.type === TransactionType.INCOME)
        .reduce((sum, transaction) => sum + Number(transaction.amount), 0);
    const totalExpenses = monthlyTransactions
        .filter((transaction) => transaction.type === TransactionType.EXPENSE)
        .reduce((sum, transaction) => sum + Number(transaction.amount), 0);
    const monthlyIncome = resolveMonthlyIncome(Number(user.monthlyIncome), transactionIncome);
    const transactionCategoryTotals = deriveTransactionCategoryTotals(monthlyTransactions);
    const transactionTotalsByCategory = transactionCategoryTotals.reduce<Record<string, number>>((accumulator, item) => {
        accumulator[item.category] = item.spent;
        return accumulator;
    }, {});
    const budgetByCategory = monthlyBudgets.reduce<Record<string, { spent: number; allocated: number }>>((accumulator, budget) => {
        accumulator[budget.category] = {
            spent: Number(budget.spent),
            allocated: Number(budget.allocated)
        };
        return accumulator;
    }, {});
    const recurringExpenses = [...recurringBudgetCategories].reduce(
        (sum, category) => sum + (transactionTotalsByCategory[category] ?? budgetByCategory[category]?.spent ?? 0),
        0
    );

    const variableSpending = Math.max(0, totalExpenses - recurringExpenses);
    const freeCashFlow = monthlyIncome - totalExpenses - Number(user.debtMonthlyCost);
    const savingsRate = monthlyIncome === 0 ? 0 : ((monthlyIncome - totalExpenses) / monthlyIncome) * 100;

    return {
        userId: user.id,
        generatedAt: new Date().toISOString(),
        monthlyIncome,
        recurringExpenses,
        variableSpending,
        totalExpenses,
        freeCashFlow,
        savingsRate,
        debtBalance: Number(user.debtBalance),
        debtMonthlyCost: Number(user.debtMonthlyCost),
        preferredLifestyle: user.lifestyle,
        riskTolerance: user.riskTolerance,
        budgetPerformance: [...new Set([...monthlyBudgets.map((budget) => budget.category), ...transactionCategoryTotals.map((item) => item.category)])].map(
            (category) => ({
                category,
                spent: transactionTotalsByCategory[category] ?? budgetByCategory[category]?.spent ?? 0,
                budget: budgetByCategory[category]?.allocated ?? 0,
                recurring: recurringBudgetCategories.has(category)
            })
        ),
        goals: user.goals.map((goal) => ({
            id: goal.id,
            title: goal.title,
            targetAmount: Number(goal.targetAmount),
            currentAmount: Number(goal.currentAmount),
            monthlyContribution: Number(goal.monthlyContribution),
            targetDate: goal.targetDate.toISOString(),
            status: goal.status
        }))
    };
}
