import { LifestylePreference, RiskTolerance } from "@prisma/client";
import { z } from "zod";

export const financeGoalSchema = z.object({
    id: z.string(),
    title: z.string(),
    targetAmount: z.number(),
    currentAmount: z.number(),
    monthlyContribution: z.number(),
    targetDate: z.string(),
    status: z.enum(["ON_TRACK", "AT_RISK", "COMPLETED"])
});

export const spendingCategorySchema = z.object({
    category: z.string(),
    spent: z.number(),
    budget: z.number(),
    recurring: z.boolean()
});

export const aiContextSchema = z.object({
    userId: z.string(),
    generatedAt: z.string(),
    monthlyIncome: z.number(),
    recurringExpenses: z.number(),
    variableSpending: z.number(),
    totalExpenses: z.number(),
    freeCashFlow: z.number(),
    savingsRate: z.number(),
    debtBalance: z.number(),
    debtMonthlyCost: z.number(),
    preferredLifestyle: z.nativeEnum(LifestylePreference),
    riskTolerance: z.nativeEnum(RiskTolerance),
    budgetPerformance: z.array(spendingCategorySchema),
    goals: z.array(financeGoalSchema)
});

export const recommendationSchema = z.object({
    title: z.string(),
    rationale: z.string(),
    action: z.string(),
    tradeoff: z.string(),
    impact: z.enum(["low", "medium", "high"])
});

export const weeklyActionSchema = z.object({
    weekOf: z.string(),
    focus: z.string(),
    actions: z.array(z.string()),
    watchouts: z.array(z.string())
});

export const monthlyReviewSchema = z.object({
    summary: z.string(),
    wins: z.array(z.string()),
    risks: z.array(z.string()),
    adjustments: z.array(z.string())
});

export const affordThisSchema = z.object({
    itemName: z.string(),
    itemCost: z.number(),
    paymentType: z.enum(["one_time", "monthly"]),
    decision: z.enum(["yes", "not_yet", "risky"]),
    explanation: z.string(),
    safeAlternative: z.string().nullable(),
    tradeoffs: z.array(z.string())
});

export const affordabilityInputSchema = affordThisSchema.pick({
    itemName: true,
    itemCost: true,
    paymentType: true
});

export const behavioralInsightSchema = z.object({
    pattern: z.string(),
    whyItMatters: z.string(),
    coaching: z.string()
});

export const aiStrategyResponseSchema = z.object({
    profileSummary: z.string(),
    budgetSuggestions: z.array(recommendationSchema),
    spendingInsights: z.array(behavioralInsightSchema),
    monthlyReview: monthlyReviewSchema,
    weeklyActionPlan: weeklyActionSchema,
    cashFlowWarnings: z.array(z.string()),
    goalAccelerationSuggestions: z.array(recommendationSchema),
    affordAnalysisTemplate: affordThisSchema.optional(),
    generatedBy: z.enum(["rules", "hybrid"]),
    model: z.string()
});

export type AIContext = z.infer<typeof aiContextSchema>;
export type AIStrategyResponse = z.infer<typeof aiStrategyResponseSchema>;
export type AffordabilityInput = z.infer<typeof affordabilityInputSchema>;
export type AffordabilityResponse = z.infer<typeof affordThisSchema>;
