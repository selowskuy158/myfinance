import { hash } from "bcryptjs";
import { LifestylePreference, PrismaClient, GoalStatus, RiskTolerance, TransactionType } from "@prisma/client";

const prisma = new PrismaClient();
const demoPassword = "MyFinanceDemo!";

async function main() {
    await prisma.coachMessage.deleteMany();
    await prisma.aIInsight.deleteMany();
    await prisma.goal.deleteMany();
    await prisma.budget.deleteMany();
    await prisma.transaction.deleteMany();
    await prisma.user.deleteMany();

    const user = await prisma.user.create({
        data: {
            email: "alex@myfinance.ai",
            name: "Alex Rivera",
            passwordHash: await hash(demoPassword, 10),
            monthlyIncome: 9200,
            monthlySavings: 1650,
            householdSize: 2,
            debtBalance: 11800,
            debtMonthlyCost: 420,
            riskTolerance: RiskTolerance.MODERATE,
            lifestyle: LifestylePreference.BALANCED
        }
    });

    const month = new Date("2026-03-01T00:00:00.000Z");

    await prisma.transaction.createMany({
        data: [
            {
                userId: user.id,
                name: "Salary",
                merchant: "Brightline Studio",
                amount: 6400,
                type: TransactionType.INCOME,
                category: "Income",
                occurredAt: new Date("2026-03-01T12:00:00.000Z")
            },
            {
                userId: user.id,
                name: "Consulting payout",
                merchant: "Northwind Labs",
                amount: 1800,
                type: TransactionType.INCOME,
                category: "Side Income",
                occurredAt: new Date("2026-03-05T12:00:00.000Z")
            },
            {
                userId: user.id,
                name: "Mortgage",
                merchant: "Horizon Bank",
                amount: 2450,
                type: TransactionType.EXPENSE,
                category: "Housing",
                occurredAt: new Date("2026-03-03T12:00:00.000Z")
            },
            {
                userId: user.id,
                name: "Groceries",
                merchant: "Whole Foods",
                amount: 282,
                type: TransactionType.EXPENSE,
                category: "Groceries",
                occurredAt: new Date("2026-03-07T12:00:00.000Z")
            },
            {
                userId: user.id,
                name: "Dining out",
                merchant: "Mori Kitchen",
                amount: 96,
                type: TransactionType.EXPENSE,
                category: "Dining",
                occurredAt: new Date("2026-03-08T12:00:00.000Z")
            },
            {
                userId: user.id,
                name: "Streaming bundle",
                merchant: "Stream+",
                amount: 39,
                type: TransactionType.EXPENSE,
                category: "Subscriptions",
                occurredAt: new Date("2026-03-10T12:00:00.000Z")
            },
            {
                userId: user.id,
                name: "Utilities",
                merchant: "Metro Energy",
                amount: 164,
                type: TransactionType.EXPENSE,
                category: "Utilities",
                occurredAt: new Date("2026-03-11T12:00:00.000Z")
            }
        ]
    });

    await prisma.budget.createMany({
        data: [
            { userId: user.id, category: "Housing", allocated: 2500, spent: 2450, month },
            { userId: user.id, category: "Groceries", allocated: 650, spent: 282, month },
            { userId: user.id, category: "Dining", allocated: 320, spent: 96, month },
            { userId: user.id, category: "Subscriptions", allocated: 90, spent: 39, month },
            { userId: user.id, category: "Utilities", allocated: 220, spent: 164, month },
            { userId: user.id, category: "Savings", allocated: 1650, spent: 980, month }
        ]
    });

    await prisma.goal.createMany({
        data: [
            {
                userId: user.id,
                title: "Emergency Fund",
                targetAmount: 12000,
                currentAmount: 8400,
                targetDate: new Date("2026-09-01T00:00:00.000Z"),
                monthlyContribution: 600,
                status: GoalStatus.ON_TRACK
            },
            {
                userId: user.id,
                title: "Italy Trip",
                targetAmount: 4800,
                currentAmount: 1700,
                targetDate: new Date("2026-11-15T00:00:00.000Z"),
                monthlyContribution: 450,
                status: GoalStatus.AT_RISK
            }
        ]
    });

    await prisma.aIInsight.createMany({
        data: [
            {
                userId: user.id,
                title: "Protect next month’s cash flow",
                summary: "Dining and subscriptions are pacing 18% above your normal week-one pattern. Hold dining under $140 for the rest of this week to preserve your savings target.",
                actionLabel: "Review transactions",
                actionPath: "/transactions",
                priority: 3
            },
            {
                userId: user.id,
                title: "Shift $220 to your emergency fund on payday",
                summary: "You can move an extra $220 into savings without putting your housing and grocery budgets at risk this month.",
                actionLabel: "View goals",
                actionPath: "/goals",
                priority: 2
            },
            {
                userId: user.id,
                title: "Your Italy goal needs a correction",
                summary: "At the current pace, you will miss your trip goal by about $850. Raising the monthly contribution to $560 would put it back on track.",
                actionLabel: "Adjust goal",
                actionPath: "/goals",
                priority: 1
            }
        ]
    });
}

main()
    .then(async () => {
        await prisma.$disconnect();
    })
    .catch(async (error) => {
        console.error(error);
        await prisma.$disconnect();
        process.exit(1);
    });
