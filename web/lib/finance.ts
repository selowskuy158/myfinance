import { TransactionType } from "@prisma/client";

import { getCurrentMonthKey, getMonthKey } from "@/lib/calendar";

type FinanceTransaction = {
    occurredAt: Date;
};

type FinanceBudget = {
    month: Date;
};

type CategorizedTransaction = {
    amount: number | { toString(): string };
    type: TransactionType;
    category: string;
};

export const recurringBudgetCategories = new Set(["Housing", "Subscriptions", "Utilities"]);
export const expenseCategories = ["Housing", "Groceries", "Dining", "Subscriptions", "Utilities", "Travel", "Savings"];
export const incomeCategories = ["Income", "Side Income"];

export function getMonthlyTransactions<T extends FinanceTransaction>(transactions: readonly T[], referenceDate = new Date()) {
    const monthKey = getCurrentMonthKey(referenceDate);
    return transactions.filter((transaction) => getMonthKey(transaction.occurredAt) === monthKey);
}

export function getMonthlyBudgets<T extends FinanceBudget>(budgets: readonly T[], referenceDate = new Date()) {
    const monthKey = getCurrentMonthKey(referenceDate);
    return budgets.filter((budget) => getMonthKey(budget.month) === monthKey);
}

export function deriveTransactionCategoryTotals<T extends CategorizedTransaction>(transactions: readonly T[]) {
    return Object.entries(
        transactions
            .filter((transaction) => transaction.type === TransactionType.EXPENSE)
            .reduce<Record<string, number>>((accumulator, transaction) => {
                accumulator[transaction.category] = (accumulator[transaction.category] ?? 0) + Number(transaction.amount);
                return accumulator;
            }, {})
    ).map(([category, spent]) => ({ category, spent }));
}

export function resolveMonthlyIncome(profileMonthlyIncome: number, transactionIncome: number) {
    return transactionIncome > 0 ? transactionIncome : profileMonthlyIncome;
}

export function buildSpendByCategory({
    budgets,
    transactionCategoryTotals
}: {
    budgets: Array<{
        category: string;
        allocatedValue: number;
        spentValue: number;
    }>;
    transactionCategoryTotals: Array<{
        category: string;
        spent: number;
    }>;
}) {
    const budgetByCategory = budgets.reduce<Record<string, { allocatedValue: number; spentValue: number }>>(
        (accumulator, budget) => {
            accumulator[budget.category] = budget;
            return accumulator;
        },
        {}
    );
    const transactionTotalsByCategory = transactionCategoryTotals.reduce<Record<string, number>>((accumulator, item) => {
        accumulator[item.category] = item.spent;
        return accumulator;
    }, {});

    return [...new Set([...budgets.map((budget) => budget.category), ...transactionCategoryTotals.map((item) => item.category)])]
        .filter((category) => category !== "Savings" && !incomeCategories.includes(category))
        .map((category) => ({
            category,
            spent: transactionTotalsByCategory[category] ?? budgetByCategory[category]?.spentValue ?? 0,
            allocated: budgetByCategory[category]?.allocatedValue ?? 0
        }))
        .sort((left, right) => right.spent - left.spent);
}
