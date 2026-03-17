import { AIContext, AffordabilityInput } from "@/lib/ai/types";
import { financeSystemPrompt } from "@/lib/ai/system-prompt";

export function buildStrategyPrompt(context: AIContext) {
    return {
        system: financeSystemPrompt,
        user: `
Generate a monthly strategy and weekly action plan using this user context:

${JSON.stringify(context, null, 2)}

Return JSON with:
- profileSummary
- budgetSuggestions
- spendingInsights
- monthlyReview
- weeklyActionPlan
- cashFlowWarnings
- goalAccelerationSuggestions
- generatedBy
- model
`.trim()
    };
}

export function buildAffordabilityPrompt(context: AIContext, input: AffordabilityInput) {
    return {
        system: financeSystemPrompt,
        user: `
Analyze whether this purchase is affordable for the user, using the supplied financial context.

User context:
${JSON.stringify(context, null, 2)}

Purchase request:
${JSON.stringify(input, null, 2)}

Return JSON with:
- itemName
- itemCost
- paymentType
- decision
- explanation
- safeAlternative
- tradeoffs
`.trim()
    };
}

export function buildChatPrompt(context: AIContext, question: string) {
    return {
        system: financeSystemPrompt,
        user: `
Answer the user's finance question using the supplied personal finance context.

Finance context:
${JSON.stringify(context, null, 2)}

User question:
${question}

Instructions:
- return plain text only, not JSON, markdown objects, or code blocks
- answer in short paragraphs
- start with the direct answer
- include concrete numbers from the context when possible
- if there is a meaningful risk, say it plainly
- end with one clear next action
- do not invent facts that are not present in the context
`.trim()
    };
}
