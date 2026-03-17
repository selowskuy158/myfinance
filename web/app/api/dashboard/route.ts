import { NextResponse } from "next/server";

import { handleApiError, serializeInsight, serializeTransaction } from "@/lib/api";
import { getDashboardData } from "@/lib/data";

export async function GET() {
    try {
        const data = await getDashboardData({ requireAuth: true });

        return NextResponse.json({
            ...data,
            recentTransactions: data.recentTransactions.map(serializeTransaction),
            user: {
                id: data.user.id,
                email: data.user.email,
                name: data.user.name,
                monthlyIncomeValue: Number(data.user.monthlyIncome),
                monthlySavingsValue: Number(data.user.monthlySavings),
                householdSize: data.user.householdSize,
                debtBalanceValue: Number(data.user.debtBalance),
                debtMonthlyCostValue: Number(data.user.debtMonthlyCost),
                riskTolerance: data.user.riskTolerance,
                lifestyle: data.user.lifestyle,
                insights: data.user.insights.map(serializeInsight)
            }
        });
    } catch (error) {
        return handleApiError(error, "Unable to load dashboard data right now.");
    }
}
