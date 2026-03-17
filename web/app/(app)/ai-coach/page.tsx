import { AIAssistantPanel } from "@/components/ai-assistant-panel";
import { Card } from "@/components/card";
import { PageHeader } from "@/components/page-header";
import { generateAIStrategy } from "@/lib/ai/engine";
import { hasLiveAIProvider } from "@/lib/ai/provider";
import { getCoachMessageHistory } from "@/lib/data";

export const dynamic = "force-dynamic";

export default async function AICoachPage() {
    const hasLiveAI = hasLiveAIProvider();
    const [strategy, initialMessages] = await Promise.all([
        generateAIStrategy({ preferLive: hasLiveAI }),
        getCoachMessageHistory(16)
    ]);

    return (
        <div className="pb-10">
            <PageHeader
                eyebrow="AI Coach"
                title="A dedicated money strategy workspace."
                description="This is now a full AI coaching page: a large live assistant area, real-time affordability analysis, and the structured monthly strategy underneath."
            />

            <AIAssistantPanel hasLiveAI={hasLiveAI} initialMessages={initialMessages} />

            <div className="mt-6 grid gap-4 xl:grid-cols-[1.05fr_0.95fr]">
                <Card className="space-y-6">
                    <div>
                        <p className="text-sm font-medium text-slate-500">Current AI assessment</p>
                        <h2 className="mt-1 text-3xl font-semibold tracking-tight text-slate-950">Monthly strategy</h2>
                        <p className="text-muted-strong mt-3 text-sm leading-6">{strategy.profileSummary}</p>
                    </div>

                    <section className="space-y-4">
                        <div>
                            <p className="text-sm font-medium text-slate-500">Budget coach</p>
                            <h3 className="mt-1 text-xl font-semibold tracking-tight text-slate-950">
                                Personalized budgeting suggestions
                            </h3>
                        </div>

                        {strategy.budgetSuggestions.map((item) => (
                            <div key={item.title} className="rounded-[28px] border border-slate-200 bg-slate-50 p-5">
                                <div className="flex items-center justify-between">
                                    <h4 className="text-lg font-semibold tracking-tight text-slate-950">{item.title}</h4>
                                    <span className="rounded-full bg-slate-950 px-3 py-1 text-xs font-semibold uppercase text-white">
                                        {item.impact}
                                    </span>
                                </div>
                                <p className="text-muted-strong mt-3 text-sm leading-6">{item.rationale}</p>
                                <p className="mt-3 text-sm font-semibold text-slate-950">Action: {item.action}</p>
                                <p className="text-muted-soft mt-2 text-sm leading-6">Tradeoff: {item.tradeoff}</p>
                            </div>
                        ))}
                    </section>

                    <section className="space-y-4">
                        <div>
                            <p className="text-sm font-medium text-slate-500">Behavioral analyst</p>
                            <h3 className="mt-1 text-xl font-semibold tracking-tight text-slate-950">
                                Spending behavior insights
                            </h3>
                        </div>

                        {strategy.spendingInsights.map((item) => (
                            <div key={item.pattern} className="panel-dark rounded-[28px] p-5">
                                <p className="text-sm font-semibold text-emerald-300">{item.pattern}</p>
                                <p className="text-on-dark-muted mt-3 text-sm leading-6">{item.whyItMatters}</p>
                                <p className="text-on-dark-strong mt-3 text-sm font-medium">Coach note: {item.coaching}</p>
                            </div>
                        ))}
                    </section>
                </Card>

                <div className="space-y-4">
                    <Card className="space-y-4">
                        <div>
                            <p className="text-sm font-medium text-slate-500">Weekly action plan</p>
                            <h2 className="mt-1 text-2xl font-semibold tracking-tight text-slate-950">
                                {strategy.weeklyActionPlan.focus}
                            </h2>
                        </div>
                        <div className="space-y-3">
                            {strategy.weeklyActionPlan.actions.map((action) => (
                                <div key={action} className="rounded-3xl bg-slate-50 px-4 py-4 text-sm font-medium text-slate-700">
                                    {action}
                                </div>
                            ))}
                        </div>
                        <div className="rounded-3xl border border-amber-200 bg-amber-50 px-4 py-4">
                            <p className="text-sm font-semibold text-amber-900">Watchouts</p>
                            <ul className="mt-2 space-y-2 text-sm leading-6 text-amber-900/80">
                                {strategy.weeklyActionPlan.watchouts.map((watchout) => (
                                    <li key={watchout}>{watchout}</li>
                                ))}
                            </ul>
                        </div>
                    </Card>

                    <Card className="space-y-4">
                        <div>
                            <p className="text-sm font-medium text-slate-500">Cash flow planner</p>
                            <h2 className="mt-1 text-2xl font-semibold tracking-tight text-slate-950">Warnings and review</h2>
                        </div>
                        <div className="space-y-3">
                            {strategy.cashFlowWarnings.length > 0 ? (
                                strategy.cashFlowWarnings.map((warning) => (
                                    <div key={warning} className="rounded-3xl bg-rose-50 px-4 py-4 text-sm font-medium text-rose-800">
                                        {warning}
                                    </div>
                                ))
                            ) : (
                                <div className="rounded-3xl bg-emerald-50 px-4 py-4 text-sm font-medium text-emerald-800">
                                    No immediate cash flow warning. The current month is stable if category drift stays contained.
                                </div>
                            )}
                        </div>
                        <div className="rounded-3xl bg-slate-50 px-4 py-4">
                            <p className="text-sm font-semibold text-slate-950">{strategy.monthlyReview.summary}</p>
                            <div className="mt-4 grid gap-4">
                                <ReviewList title="Wins" items={strategy.monthlyReview.wins} />
                                <ReviewList title="Risks" items={strategy.monthlyReview.risks} />
                                <ReviewList title="Adjustments" items={strategy.monthlyReview.adjustments} />
                            </div>
                        </div>
                    </Card>

                    <Card className="space-y-4">
                        <div>
                            <p className="text-sm font-medium text-slate-500">Goal optimizer</p>
                            <h2 className="mt-1 text-2xl font-semibold tracking-tight text-slate-950">
                                Goal acceleration suggestions
                            </h2>
                        </div>
                        <div className="space-y-3">
                            {strategy.goalAccelerationSuggestions.map((item) => (
                                <div key={item.title} className="rounded-3xl border border-slate-200 px-4 py-4">
                                    <p className="font-semibold text-slate-950">{item.title}</p>
                                    <p className="mt-2 text-sm leading-6 text-slate-600">{item.rationale}</p>
                                    <p className="mt-2 text-sm font-medium text-slate-950">Action: {item.action}</p>
                                    <p className="mt-2 text-sm leading-6 text-slate-500">Tradeoff: {item.tradeoff}</p>
                                </div>
                            ))}
                        </div>
                    </Card>
                </div>
            </div>
        </div>
    );
}

function ReviewList({ title, items }: { title: string; items: string[] }) {
    return (
        <div>
            <p className="text-sm font-semibold text-slate-950">{title}</p>
            <ul className="mt-2 space-y-2 text-sm leading-6 text-slate-600">
                {items.map((item) => (
                    <li key={item}>{item}</li>
                ))}
            </ul>
        </div>
    );
}
