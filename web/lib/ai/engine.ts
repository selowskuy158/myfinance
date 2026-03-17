import { LifestylePreference, RiskTolerance } from "@prisma/client";

import { buildAIContext } from "@/lib/ai/context";
import { buildAffordabilityPrompt, buildChatPrompt, buildStrategyPrompt } from "@/lib/ai/prompt-templates";
import { getAIProvider } from "@/lib/ai/provider";
import {
    AIContext,
    AIStrategyResponse,
    AffordabilityInput,
    AffordabilityResponse,
    aiStrategyResponseSchema,
    affordThisSchema
} from "@/lib/ai/types";
import { formatCurrency } from "@/lib/format";

async function withTimeout<T>(promise: Promise<T | null>, timeoutMs: number) {
    return await Promise.race([
        promise,
        new Promise<null>((resolve) => {
            setTimeout(() => resolve(null), timeoutMs);
        })
    ]);
}

function getBufferTarget(context: AIContext) {
    const lifestyleMultiplier =
        context.preferredLifestyle === LifestylePreference.MINIMAL
            ? 0.85
            : context.preferredLifestyle === LifestylePreference.FLEXIBLE
              ? 1.12
              : 1;

    const riskMultiplier =
        context.riskTolerance === RiskTolerance.CONSERVATIVE
            ? 1.25
            : context.riskTolerance === RiskTolerance.AGGRESSIVE
              ? 0.85
              : 1;

    return Math.round((context.recurringExpenses + context.debtMonthlyCost) * lifestyleMultiplier * riskMultiplier);
}

function highestPressureCategory(context: AIContext) {
    const sorted = [...context.budgetPerformance].sort(
        (left, right) => right.spent / Math.max(right.budget, 1) - left.spent / Math.max(left.budget, 1)
    );

    return (
        sorted[0] ?? {
            category: "core spending",
            spent: 0,
            budget: 0,
            recurring: false
        }
    );
}

function buildRulesStrategy(context: AIContext): AIStrategyResponse {
    const bufferTarget = getBufferTarget(context);
    const pressureCategory = highestPressureCategory(context);
    const atRiskGoals = context.goals.filter((goal) => goal.status === "AT_RISK");
    const freeCash = context.freeCashFlow;

    const budgetSuggestions = [
        {
            title: "Protect fixed obligations first",
            rationale: `Your recurring bills plus debt require about ${formatCurrency(
                context.recurringExpenses + context.debtMonthlyCost
            )} this month.`,
            action: `Keep at least ${formatCurrency(bufferTarget)} uncommitted until all fixed payments clear.`,
            tradeoff: "This reduces lifestyle flexibility now, but lowers the chance of needing credit later.",
            impact: "high" as const
        },
        {
            title: `Reset ${pressureCategory.category.toLowerCase()} to a realistic ceiling`,
            rationale: `${pressureCategory.category} is pacing at ${Math.round(
                (pressureCategory.spent / Math.max(pressureCategory.budget, 1)) * 100
            )}% of budget usage already.`,
            action: `Cap the rest of this month's ${pressureCategory.category.toLowerCase()} spend at ${formatCurrency(
                Math.max(0, pressureCategory.budget - pressureCategory.spent)
            )}.`,
            tradeoff: "You may need to delay a few discretionary purchases, but it protects your savings target.",
            impact: "medium" as const
        }
    ];

    if (freeCash > 0 && atRiskGoals.length > 0) {
        budgetSuggestions.push({
            title: "Redirect a slice of free cash to your highest-risk goal",
            rationale: `${atRiskGoals[0].title} is behind plan, while your current free cash flow is ${formatCurrency(freeCash)}.`,
            action: `Move ${formatCurrency(Math.min(Math.round(freeCash * 0.3), 300))} this month toward ${atRiskGoals[0].title}.`,
            tradeoff: "That slows discretionary spending, but avoids a larger catch-up later.",
            impact: "medium"
        });
    }

    const spendingInsights = [
        {
            pattern: `${pressureCategory.category} is your current pressure point`,
            whyItMatters: "Overspending usually compounds when the highest-pressure category goes unchecked in the first half of the month.",
            coaching: `Use a visible cap for ${pressureCategory.category.toLowerCase()} and review it before the weekend.`
        },
        {
            pattern: "Recurring costs are doing most of the damage, not one-off mistakes",
            whyItMatters: "That means your best improvements come from structure, not guilt or overcorrection.",
            coaching: "Keep discretionary spending simple, but focus negotiations and optimizations on fixed monthly costs first."
        }
    ];

    const cashFlowWarnings = [];

    if (context.freeCashFlow < 0) {
        cashFlowWarnings.push("Your current monthly plan is cash-flow negative after debt and spending.");
    }

    if (context.debtMonthlyCost > context.monthlyIncome * 0.12) {
        cashFlowWarnings.push("Debt service is taking a meaningful share of monthly income and limits savings flexibility.");
    }

    if (context.savingsRate < 15) {
        cashFlowWarnings.push("Savings rate is below a healthy cushion level for most households.");
    }

    const goalAccelerationSuggestions = context.goals.map((goal) => {
        const remaining = goal.targetAmount - goal.currentAmount;
        const suggestedBoost = Math.max(0, Math.min(remaining * 0.08, Math.max(0, freeCash) * 0.4));

        return {
            title: `Accelerate ${goal.title}`,
            rationale: `You still need ${formatCurrency(remaining)} to complete this goal.`,
            action:
                suggestedBoost > 0
                    ? `Increase the monthly contribution by ${formatCurrency(suggestedBoost)} while free cash stays positive.`
                    : "Keep the current contribution and avoid adding new discretionary commitments this month.",
            tradeoff:
                suggestedBoost > 0
                    ? "Faster progress now means less room for flexible spending."
                    : "Progress stays slower, but your monthly plan remains more resilient.",
            impact: goal.status === "AT_RISK" ? ("high" as const) : ("medium" as const)
        };
    });

    return aiStrategyResponseSchema.parse({
        profileSummary: `You earn about ${formatCurrency(context.monthlyIncome)} per month, carry ${formatCurrency(
            context.debtBalance
        )} in debt, and currently save about ${Math.round(context.savingsRate)}% of income. Your plan should prioritize ${
            context.riskTolerance === RiskTolerance.CONSERVATIVE ? "stability and buffer building" : "balanced growth and steady progress"
        } while protecting a ${context.preferredLifestyle.toLowerCase()} lifestyle.`,
        budgetSuggestions,
        spendingInsights,
        monthlyReview: {
            summary: `This month is fundamentally workable, but your margin depends on containing ${pressureCategory.category.toLowerCase()} and keeping fixed obligations covered early.`,
            wins: [
                `Income covers current spending with ${formatCurrency(Math.max(context.freeCashFlow, 0))} of room before optional decisions.`,
                "Your budget categories are clear enough to support targeted changes."
            ],
            risks: cashFlowWarnings.length > 0 ? cashFlowWarnings : ["No major cash flow warning yet, but category drift can still erode the month."],
            adjustments: [
                `Keep a protected cash buffer of ${formatCurrency(bufferTarget)}.`,
                `Review ${pressureCategory.category.toLowerCase()} twice per week instead of waiting for month end.`
            ]
        },
        weeklyActionPlan: {
            weekOf: new Date().toISOString().slice(0, 10),
            focus: `Stabilize cash flow and keep ${pressureCategory.category.toLowerCase()} under control.`,
            actions: [
                `Hold at least ${formatCurrency(bufferTarget)} aside for fixed bills and debt.`,
                `Keep remaining ${pressureCategory.category.toLowerCase()} spend below ${formatCurrency(
                    Math.max(0, pressureCategory.budget - pressureCategory.spent)
                )}.`,
                atRiskGoals[0]
                    ? `Add one extra transfer toward ${atRiskGoals[0].title} if this week's spending stays on plan.`
                    : "Keep savings contributions automatic and avoid adding new recurring charges."
            ],
            watchouts: [
                "Do not treat positive free cash as fully available until recurring payments have cleared.",
                "If dining or convenience spending spikes this week, reduce one low-priority discretionary category immediately."
            ]
        },
        cashFlowWarnings,
        goalAccelerationSuggestions,
        generatedBy: "rules",
        model: "deterministic-finance-engine-v1"
    });
}

function buildRulesAffordability(context: AIContext, input: AffordabilityInput): AffordabilityResponse {
    const protectedCash = getBufferTarget(context);
    const remainingAfterPurchase = context.freeCashFlow - input.itemCost;
    const recurringPurchase = input.paymentType === "monthly";

    let decision: "yes" | "not_yet" | "risky" = "yes";
    let explanation = recurringPurchase
        ? "The recurring cost fits your current monthly margin without crowding out fixed obligations."
        : "The purchase fits your current monthly margin without pressuring your fixed obligations.";
    let safeAlternative: string | null = null;

    if (remainingAfterPurchase < 0 || (recurringPurchase && remainingAfterPurchase < protectedCash * 0.45)) {
        decision = "risky";
        explanation = recurringPurchase
            ? "This recurring cost would leave too little reliable room each month after bills, debt, and normal category drift."
            : "This purchase would push your current month below a safe cash position after bills and debt.";
        safeAlternative = recurringPurchase
            ? `Keep the monthly cost closer to ${formatCurrency(Math.max(context.freeCashFlow - protectedCash * 0.45, 0))} or wait until free cash improves.`
            : `Wait until you have at least ${formatCurrency(Math.abs(remainingAfterPurchase) + protectedCash)} of free buffer.`;
    } else if (remainingAfterPurchase < protectedCash * 0.35 || (recurringPurchase && remainingAfterPurchase < protectedCash * 0.7)) {
        decision = "not_yet";
        explanation = recurringPurchase
            ? "You can technically cover it, but the monthly commitment would leave too little margin for the rest of the plan."
            : "You can technically cover it, but it would leave too little margin for the rest of the month.";
        safeAlternative = recurringPurchase
            ? `Reduce the monthly cost to about ${formatCurrency(Math.max(context.freeCashFlow - protectedCash * 0.7, 0))} or postpone it one pay cycle.`
            : `Reduce the cost to about ${formatCurrency(Math.max(context.freeCashFlow - protectedCash * 0.35, 0))} or delay it one pay cycle.`;
    }

    return affordThisSchema.parse({
        itemName: input.itemName,
        itemCost: input.itemCost,
        paymentType: input.paymentType,
        decision,
        explanation,
        safeAlternative,
        tradeoffs: [
            recurringPurchase
                ? `Taking it on now leaves about ${formatCurrency(Math.max(remainingAfterPurchase, 0))} of monthly room after current obligations.`
                : `Buying it now leaves about ${formatCurrency(Math.max(remainingAfterPurchase, 0))} of monthly room after current obligations.`,
            "Using cash now may slow debt payoff or goal contributions depending on what else changes this month."
        ]
    });
}

function buildRulesChatReply(context: AIContext) {
    const strategy = buildRulesStrategy(context);

    return [
        strategy.profileSummary,
        "",
        "Most practical next move:",
        strategy.budgetSuggestions[0]?.action ?? "Keep fixed costs covered first and protect your cash buffer.",
        "",
        "Why this matters:",
        strategy.budgetSuggestions[0]?.rationale ?? "Your current monthly margin depends on keeping fixed obligations protected.",
        "",
        "Main tradeoff:",
        strategy.budgetSuggestions[0]?.tradeoff ?? "Tighter spending now protects flexibility later."
    ].join("\n");
}

async function buildChatBundle(question: string) {
    const context = await buildAIContext();

    return {
        context,
        bundle: buildChatPrompt(context, question)
    };
}

export async function generateAIStrategy(options?: { preferLive?: boolean }) {
    const context = await buildAIContext();
    const preferLive = options?.preferLive ?? false;

    if (preferLive) {
        const bundle = buildStrategyPrompt(context);
        const provider = getAIProvider();
        const providerResponse = await withTimeout(provider.generateStrategy(bundle), 8000);

        if (providerResponse) {
            return providerResponse;
        }
    }

    return buildRulesStrategy(context);
}

export async function analyzeAffordability(input: AffordabilityInput) {
    const context = await buildAIContext();
    const bundle = buildAffordabilityPrompt(context, input);
    const provider = getAIProvider();
    const providerResponse = await withTimeout(provider.generateAffordability(bundle), 10000);

    if (providerResponse) {
        return providerResponse;
    }

    return buildRulesAffordability(context, input);
}

export async function answerFinanceQuestion(question: string) {
    const { context, bundle } = await buildChatBundle(question);
    const provider = getAIProvider();
    const providerResponse = await withTimeout(provider.generateChatReply(bundle), 12000);

    if (providerResponse) {
        const trimmed = providerResponse.trim();

        if (!trimmed.startsWith("{")) {
            return trimmed;
        }
    }

    return buildRulesChatReply(context);
}

export async function startFinanceQuestionStream(question: string) {
    const { context, bundle } = await buildChatBundle(question);
    const provider = getAIProvider();
    const providerStream = await provider.streamChatReply(bundle);

    if (providerStream) {
        return {
            usingRealAI: true,
            model: provider.getModelName(),
            stream: providerStream
        };
    }

    const reply = buildRulesChatReply(context);

    return {
        usingRealAI: false,
        model: "deterministic-finance-engine-v1",
        stream: (async function* () {
            for (const chunk of reply.match(/.{1,28}(\s|$)|.{1,28}/g) ?? [reply]) {
                yield chunk;
                await new Promise((resolve) => setTimeout(resolve, 16));
            }
        })()
    };
}
