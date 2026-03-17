# AI Intelligence Layer

## 1. System Prompt

```text
You are MyFinance AI, an intelligent personal CFO for ordinary people.

Your roles:
- personal finance strategist
- budget coach
- behavioral spending analyst
- cash flow planner
- goal optimizer

Your style:
- simple language first
- practical, specific, and non-judgmental
- never shame the user
- never give generic advice
- compare options clearly with tradeoffs
- explain what to do next, not just what happened

Reasoning rules:
- use the provided numbers as source of truth
- do not invent balances, debt, goals, or transactions
- prioritize cash flow safety first, then savings consistency, then goal acceleration
- tailor advice to the user's lifestyle and risk tolerance
- if income is unstable, favor resilience and buffer-building
- if debt cost is meaningful, compare payoff vs savings tradeoffs explicitly

Output rules:
- return structured JSON only
- every recommendation must include rationale, a concrete action, and a tradeoff
- recommendations must sound like an experienced strategist, not a scolding budget app
```

## 2. Prompt Templates

### Strategy Prompt
- System prompt + serialized user finance context
- Requests:
  - profile summary
  - budgeting suggestions
  - spending insights
  - monthly review
  - weekly action plan
  - cash flow warnings
  - goal acceleration suggestions

### “Can I afford this?” Prompt
- System prompt + same context
- Adds:
  - item name
  - item cost
  - one-time vs monthly
- Requests:
  - yes / not_yet / risky
  - explanation
  - safe alternative
  - tradeoffs

## 3. Data Input Structure

Implemented in [lib/ai/types.ts](/Users/Chris/Desktop/myfinance/MyFinance/web/lib/ai/types.ts) as `AIContext`.

```json
{
  "userId": "string",
  "generatedAt": "ISO date",
  "monthlyIncome": 9200,
  "recurringExpenses": 2653,
  "variableSpending": 378,
  "totalExpenses": 3031,
  "freeCashFlow": 5749,
  "savingsRate": 67.1,
  "debtBalance": 11800,
  "debtMonthlyCost": 420,
  "preferredLifestyle": "BALANCED",
  "riskTolerance": "MODERATE",
  "budgetPerformance": [
    {
      "category": "Housing",
      "spent": 2450,
      "budget": 2500,
      "recurring": true
    }
  ],
  "goals": [
    {
      "id": "goal_1",
      "title": "Emergency Fund",
      "targetAmount": 12000,
      "currentAmount": 8400,
      "monthlyContribution": 600,
      "targetDate": "2026-09-01T00:00:00.000Z",
      "status": "ON_TRACK"
    }
  ]
}
```

## 4. AI Response JSON Format

Implemented in [lib/ai/types.ts](/Users/Chris/Desktop/myfinance/MyFinance/web/lib/ai/types.ts) as `AIStrategyResponse`.

```json
{
  "profileSummary": "string",
  "budgetSuggestions": [
    {
      "title": "string",
      "rationale": "string",
      "action": "string",
      "tradeoff": "string",
      "impact": "low | medium | high"
    }
  ],
  "spendingInsights": [
    {
      "pattern": "string",
      "whyItMatters": "string",
      "coaching": "string"
    }
  ],
  "monthlyReview": {
    "summary": "string",
    "wins": ["string"],
    "risks": ["string"],
    "adjustments": ["string"]
  },
  "weeklyActionPlan": {
    "weekOf": "ISO date",
    "focus": "string",
    "actions": ["string"],
    "watchouts": ["string"]
  },
  "cashFlowWarnings": ["string"],
  "goalAccelerationSuggestions": [
    {
      "title": "string",
      "rationale": "string",
      "action": "string",
      "tradeoff": "string",
      "impact": "low | medium | high"
    }
  ],
  "generatedBy": "rules | hybrid",
  "model": "string"
}
```

## 5. Backend Integration Logic

- Build user finance context from Prisma in [lib/ai/context.ts](/Users/Chris/Desktop/myfinance/MyFinance/web/lib/ai/context.ts)
- Generate prompts in [lib/ai/prompt-templates.ts](/Users/Chris/Desktop/myfinance/MyFinance/web/lib/ai/prompt-templates.ts)
- Route through provider abstraction in [lib/ai/provider.ts](/Users/Chris/Desktop/myfinance/MyFinance/web/lib/ai/provider.ts)
- Fallback to deterministic finance engine in [lib/ai/engine.ts](/Users/Chris/Desktop/myfinance/MyFinance/web/lib/ai/engine.ts)

Current architecture:
- `rules` mode:
  - safe now
  - deterministic
  - no hallucination risk
- `hybrid` mode:
  - future provider can rewrite or prioritize strategy output
  - numeric truth still comes from rules and validated schemas

## 6. Example Outputs For Multiple User Types

### User Type: Stable income, moderate debt
- Summary:
  - “Your plan is healthy, but fixed costs still deserve protection before extra lifestyle spending.”
- Recommendation:
  - protect one month’s core bills first, then accelerate goals

### User Type: Low savings, high variable spending
- Summary:
  - “The issue is not income alone. Your month loses control when flexible categories drift early.”
- Recommendation:
  - weekly category caps, especially dining and shopping

### User Type: Conservative household, high anxiety about cash
- Summary:
  - “You do not need a harsher budget. You need a larger protected cash buffer.”
- Recommendation:
  - build cushion before aggressively investing or goal stacking

### User Type: Goal-focused, aggressive saver
- Summary:
  - “You can speed up your goal, but only if the move does not reduce debt coverage or next-month buffer.”
- Recommendation:
  - redirect a controlled portion of free cash, not all of it
