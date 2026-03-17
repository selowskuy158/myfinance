import { GoalStatus, LifestylePreference, RiskTolerance, TransactionType } from "@prisma/client";

import { unauthorized } from "@/lib/api";
import { getAuthenticatedUser } from "@/lib/auth";
import { deriveAIBudgeting } from "@/lib/budgeting";
import {
    buildSpendByCategory,
    deriveTransactionCategoryTotals,
    getMonthlyBudgets,
    getMonthlyTransactions,
    resolveMonthlyIncome
} from "@/lib/finance";
import { prisma } from "@/lib/prisma";

const currentMonth = new Date(new Date().getFullYear(), new Date().getMonth(), 1);

const emptyUser = {
    id: "fresh-user",
    email: "",
    name: "New User",
    createdAt: new Date(),
    updatedAt: new Date(),
    passwordHash: null,
    monthlyIncome: 0,
    monthlySavings: 0,
    householdSize: 1,
    debtBalance: 0,
    debtMonthlyCost: 0,
    wages: 0,
    sideIncome: 0,
    mortgage: 0,
    carLease: 0,
    groceries: 0,
    utilities: 0,
    lifestyleBudget: 0,
    mortgageDueDate: null,
    carLeaseDueDate: null,
    referenceMonth: currentMonth,
    riskTolerance: RiskTolerance.MODERATE,
    lifestyle: LifestylePreference.BALANCED,
    transactions: [] as Array<{
        id: string;
        userId: string;
        name: string;
        merchant: string | null;
        amount: number | { toString(): string };
        type: TransactionType;
        category: string;
        occurredAt: Date;
        notes: string | null;
        createdAt: Date;
        updatedAt: Date;
    }>,
    budgets: [
        { id: "budget_housing", userId: "fresh-user", category: "Housing", allocated: 0, spent: 0, month: currentMonth, createdAt: currentMonth, updatedAt: currentMonth },
        { id: "budget_groceries", userId: "fresh-user", category: "Groceries", allocated: 0, spent: 0, month: currentMonth, createdAt: currentMonth, updatedAt: currentMonth },
        { id: "budget_dining", userId: "fresh-user", category: "Dining", allocated: 0, spent: 0, month: currentMonth, createdAt: currentMonth, updatedAt: currentMonth },
        { id: "budget_subscriptions", userId: "fresh-user", category: "Subscriptions", allocated: 0, spent: 0, month: currentMonth, createdAt: currentMonth, updatedAt: currentMonth },
        { id: "budget_utilities", userId: "fresh-user", category: "Utilities", allocated: 0, spent: 0, month: currentMonth, createdAt: currentMonth, updatedAt: currentMonth },
        { id: "budget_savings", userId: "fresh-user", category: "Savings", allocated: 0, spent: 0, month: currentMonth, createdAt: currentMonth, updatedAt: currentMonth }
    ] as Array<{
        id: string;
        userId: string;
        category: string;
        allocated: number | { toString(): string };
        spent: number | { toString(): string };
        month: Date;
        createdAt: Date;
        updatedAt: Date;
    }>,
    goals: [] as Array<{
        id: string;
        userId: string;
        title: string;
        targetAmount: number;
        currentAmount: number;
        targetDate: Date;
        monthlyContribution: number;
        status: GoalStatus;
        createdAt: Date;
        updatedAt: Date;
    }>,
    insights: [] as Array<{
        id: string;
        userId: string;
        title: string;
        summary: string;
        actionLabel: string | null;
        actionPath: string | null;
        priority: number;
        createdAt: Date;
    }>
};

export async function getPrimaryUser(options?: { requireAuth?: boolean }) {
    const sessionUser = await getAuthenticatedUser();

    if (!sessionUser) {
        if (options?.requireAuth) {
            throw unauthorized();
        }

        return emptyUser;
    }

    const user = await prisma.user.findUnique({
        where: {
            id: sessionUser.id
        },
        include: {
            transactions: {
                orderBy: {
                    occurredAt: "desc"
                }
            },
            budgets: {
                orderBy: {
                    allocated: "desc"
                }
            },
            goals: {
                orderBy: {
                    targetDate: "asc"
                }
            },
            insights: {
                orderBy: [
                    {
                        priority: "desc"
                    },
                    {
                        createdAt: "desc"
                    }
                ]
            }
        }
    });

    if (!user && options?.requireAuth) {
        throw unauthorized();
    }

    return user ?? emptyUser;
}

export async function getDashboardData(options?: { requireAuth?: boolean }) {
    const user = await getPrimaryUser(options);

    const monthlyTransactions = getMonthlyTransactions(user.transactions);
    const monthlyBudgets = getMonthlyBudgets(user.budgets);

    const transactionIncome = monthlyTransactions
        .filter((transaction) => transaction.type === TransactionType.INCOME)
        .reduce((sum, transaction) => sum + Number(transaction.amount), 0);
    const expenses = monthlyTransactions
        .filter((transaction) => transaction.type === TransactionType.EXPENSE)
        .reduce((sum, transaction) => sum + Number(transaction.amount), 0);
    const income = resolveMonthlyIncome(Number(user.monthlyIncome), transactionIncome);
    const savingsRate = income === 0 ? 0 : ((income - expenses) / income) * 100;
    const transactionCategoryTotals = deriveTransactionCategoryTotals(monthlyTransactions);
    const transactionTotalsByCategory = transactionCategoryTotals.reduce<Record<string, number>>((accumulator, item) => {
        accumulator[item.category] = item.spent;
        return accumulator;
    }, {});

    const budgetSummary = monthlyBudgets.map((budget) => {
        const allocatedValue = Number(budget.allocated);
        const spentValue = transactionTotalsByCategory[budget.category] ?? Number(budget.spent);

        return {
            id: budget.id,
            userId: budget.userId,
            category: budget.category,
            allocatedValue,
            spentValue,
            usage: allocatedValue === 0 ? 0 : (spentValue / allocatedValue) * 100,
            month: budget.month.toISOString(),
            createdAt: budget.createdAt.toISOString(),
            updatedAt: budget.updatedAt.toISOString()
        };
    });

    const goalsSummary = user.goals.map((goal) => {
        const currentValue = Number(goal.currentAmount);
        const targetValue = Number(goal.targetAmount);
        const monthlyContributionValue = Number(goal.monthlyContribution);

        return {
            id: goal.id,
            userId: goal.userId,
            title: goal.title,
            targetDate: goal.targetDate.toISOString(),
            status: goal.status,
            createdAt: goal.createdAt.toISOString(),
            updatedAt: goal.updatedAt.toISOString(),
            currentValue,
            targetValue,
            monthlyContributionValue,
            progress: targetValue === 0 ? 0 : (currentValue / targetValue) * 100,
            tone:
                goal.status === GoalStatus.ON_TRACK
                    ? ("emerald" as const)
                    : goal.status === GoalStatus.AT_RISK
                      ? ("amber" as const)
                      : ("slate" as const)
        };
    });
    const spendByCategory = buildSpendByCategory({
        budgets: budgetSummary,
        transactionCategoryTotals
    });
    const aiBudgeting = deriveAIBudgeting({
        budgets: budgetSummary,
        transactionCategoryTotals,
        income,
        monthlySavings: Number(user.monthlySavings)
    });

    return {
        user,
        stats: {
            income,
            expenses,
            freeCash: income - expenses,
            savingsRate
        },
        spendByCategory,
        budgetSummary,
        transactionCategoryTotals,
        aiBudgeting,
        goalsSummary,
        recentTransactions: monthlyTransactions.slice(0, 6),
        isDemoMode: user.id === emptyUser.id
    };
}

export async function getCoachMessageHistory(limit = 12, options?: { requireAuth?: boolean; suppressErrors?: boolean }) {
    const sessionUser = await getAuthenticatedUser();

    if (!sessionUser) {
        if (options?.requireAuth) {
            throw unauthorized();
        }

        return [];
    }

    try {
        const messages = await prisma.coachMessage.findMany({
            where: {
                userId: sessionUser.id
            },
            orderBy: {
                createdAt: "asc"
            },
            take: Math.max(1, Math.min(limit, 50))
        });

        return messages.map((message) => ({
            id: message.id,
            role: message.role === "USER" ? ("user" as const) : ("assistant" as const),
            content: message.content,
            usedLiveModel: message.usedLiveModel,
            model: message.model,
            createdAt: message.createdAt.toISOString()
        }));
    } catch {
        if (options?.suppressErrors === false || options?.requireAuth) {
            throw new Error("Unable to load coach messages.");
        }

        return [];
    }
}
