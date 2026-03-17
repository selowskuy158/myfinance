"use client";

import { Sparkles } from "lucide-react";
import type { ReactNode } from "react";
import { useState, useTransition } from "react";

import { formatCurrency } from "@/lib/format";

type BudgetItem = {
    id: string;
    userId: string;
    category: string;
    allocatedValue: number;
    spentValue: number;
    usage: number;
    month: string;
    createdAt: string;
    updatedAt: string;
};

const starterCategories = ["Housing", "Groceries", "Dining", "Subscriptions", "Utilities", "Savings"];

function monthInputValue(value: string) {
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? new Date().toISOString().slice(0, 7) : date.toISOString().slice(0, 7);
}

export function BudgetManager({
    items,
    canEdit,
    onBudgetSaved
}: {
    items: BudgetItem[];
    canEdit: boolean;
    onBudgetSaved?: (budget: BudgetItem) => void;
}) {
    const [pending, startTransition] = useTransition();
    const [error, setError] = useState<string | null>(null);
    const [drafts, setDrafts] = useState(
        items.map((item) => ({
            id: item.id,
            category: item.category,
            allocated: String(item.allocatedValue),
            spent: String(item.spentValue),
            month: monthInputValue(item.month)
        }))
    );
    const [newBudget, setNewBudget] = useState({
        category: "Housing",
        allocated: "",
        spent: "",
        month: new Date().toISOString().slice(0, 7)
    });

    async function saveBudget(payload: {
        id?: string;
        category: string;
        allocated: string;
        spent: string;
        month: string;
    }) {
        setError(null);

        startTransition(async () => {
            try {
                const response = await fetch("/api/budgets", {
                    method: "POST",
                    headers: {
                        "Content-Type": "application/json"
                    },
                    body: JSON.stringify({
                        id: payload.id,
                        category: payload.category,
                        allocated: Number(payload.allocated || 0),
                        spent: Number(payload.spent || 0),
                        month: payload.month
                    })
                });

                const data = (await response.json()) as Partial<BudgetItem> & { error?: string };

                if (!response.ok) {
                    setError(data.error ?? "Unable to save budget.");
                    return;
                }

                if (data.id && data.category) {
                    const savedBudget = {
                        id: data.id,
                        category: data.category,
                        userId: data.userId ?? "",
                        allocatedValue: data.allocatedValue ?? 0,
                        spentValue: data.spentValue ?? 0,
                        usage: data.usage ?? 0,
                        month: data.month ?? payload.month,
                        createdAt: data.createdAt ?? new Date().toISOString(),
                        updatedAt: data.updatedAt ?? new Date().toISOString()
                    };

                    setDrafts((current) => {
                        const existingIndex = current.findIndex((item) => item.id === savedBudget.id || item.category === savedBudget.category);
                        const nextDraft = {
                            id: savedBudget.id,
                            category: savedBudget.category,
                            allocated: String(savedBudget.allocatedValue),
                            spent: String(savedBudget.spentValue),
                            month: monthInputValue(savedBudget.month)
                        };

                        if (existingIndex >= 0) {
                            return current.map((item, index) => (index === existingIndex ? nextDraft : item));
                        }

                        return [...current, nextDraft];
                    });

                    onBudgetSaved?.(savedBudget);
                }

                setNewBudget((current) => ({ ...current, allocated: "", spent: "" }));
            } catch {
                setError("Unable to save budget right now.");
            }
        });
    }

    return (
        <div className="space-y-5">
            {canEdit ? (
                <div className="surface-card rounded-[30px] border border-emerald-200/80 p-5 sm:p-6">
                    <div className="grid gap-5 xl:grid-cols-[1.15fr_0.85fr]">
                        <div>
                            <p className="text-sm font-semibold uppercase tracking-[0.18em] text-emerald-700">Budget editor</p>
                            <h2 className="mt-2 font-[var(--font-sora)] text-3xl font-semibold tracking-[-0.05em] text-slate-950">
                                Set the ceiling, keep the AI pacing tight
                            </h2>
                            <p className="text-muted-strong mt-3 max-w-2xl text-sm leading-7">
                                Add a monthly target once, then use quick inline updates as transactions land. The AI recommendations below will react immediately after each save.
                            </p>

                            <div className="mt-5 grid gap-3 md:grid-cols-2 xl:grid-cols-4">
                                <Field label="Category">
                                    <select
                                        value={newBudget.category}
                                        onChange={(event) =>
                                            setNewBudget((current) => ({ ...current, category: event.target.value }))
                                        }
                                        className={fieldClassName}
                                    >
                                        {starterCategories.map((category) => (
                                            <option key={category} value={category}>
                                                {category}
                                            </option>
                                        ))}
                                    </select>
                                </Field>
                                <Field label="Target amount">
                                    <input
                                        type="number"
                                        min="0"
                                        step="0.01"
                                        placeholder="0"
                                        value={newBudget.allocated}
                                        onChange={(event) =>
                                            setNewBudget((current) => ({ ...current, allocated: event.target.value }))
                                        }
                                        className={fieldClassName}
                                    />
                                </Field>
                                <Field label="Current spend">
                                    <input
                                        type="number"
                                        min="0"
                                        step="0.01"
                                        placeholder="0"
                                        value={newBudget.spent}
                                        onChange={(event) =>
                                            setNewBudget((current) => ({ ...current, spent: event.target.value }))
                                        }
                                        className={fieldClassName}
                                    />
                                </Field>
                                <Field label="Month">
                                    <input
                                        type="month"
                                        value={newBudget.month}
                                        onChange={(event) => setNewBudget((current) => ({ ...current, month: event.target.value }))}
                                        className={fieldClassName}
                                    />
                                </Field>
                            </div>
                        </div>

                        <div className="panel-dark rounded-[28px] p-5">
                            <div className="flex items-center gap-3">
                                <div className="rounded-2xl bg-white/8 p-2.5 text-emerald-300">
                                    <Sparkles className="size-4" />
                                </div>
                                <div>
                                    <p className="text-sm font-semibold uppercase tracking-[0.16em] text-emerald-300">AI budgeting</p>
                                    <p className="text-on-dark-muted mt-1 text-sm leading-6">
                                        Smart targets update from live spending and your current budget posture.
                                    </p>
                                </div>
                            </div>
                            <button
                                type="button"
                                onClick={() => void saveBudget(newBudget)}
                                disabled={pending}
                                className="btn-accent mt-6 w-full rounded-full px-5 py-3 text-sm font-semibold transition disabled:opacity-50"
                            >
                                {pending ? "Saving budget..." : "Save budget"}
                            </button>
                            <p className="text-on-dark-soft mt-4 text-sm leading-6">
                                Tip: set the target slightly above your real recurring baseline, then let AI flag pacing drift early.
                            </p>
                        </div>
                    </div>
                </div>
            ) : null}

            {error ? <p className="text-sm font-medium text-rose-600">{error}</p> : null}

            <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
                {drafts.map((budget, index) => {
                    const allocated = Number(budget.allocated || 0);
                    const spent = Number(budget.spent || 0);
                    const usage = Math.round(items[index]?.usage ?? 0);
                    const remaining = Math.max(0, allocated - spent);

                    return (
                        <div key={budget.id} className="surface-card rounded-[28px] p-5">
                            <div className="flex items-start justify-between gap-4">
                                <div>
                                    <p className="text-sm font-semibold uppercase tracking-[0.14em] text-slate-500">{budget.category}</p>
                                    <h3 className="kpi-value mt-2 text-4xl font-semibold text-slate-950">{formatCurrency(allocated)}</h3>
                                </div>
                                <span className="rounded-full bg-slate-950 px-3 py-1 text-xs font-semibold uppercase tracking-[0.14em] text-white">
                                    {usage}% used
                                </span>
                            </div>

                            <div className="mt-4 grid gap-3 sm:grid-cols-2">
                                <BudgetStat label="Spent" value={formatCurrency(spent)} />
                                <BudgetStat label="Remaining" value={formatCurrency(remaining)} />
                            </div>

                            {canEdit ? (
                                <div className="mt-5 grid gap-3">
                                    <Field label="Target">
                                        <input
                                            type="number"
                                            min="0"
                                            step="0.01"
                                            value={budget.allocated}
                                            onChange={(event) =>
                                                setDrafts((current) =>
                                                    current.map((item, itemIndex) =>
                                                        itemIndex === index ? { ...item, allocated: event.target.value } : item
                                                    )
                                                )
                                            }
                                            className={fieldClassName}
                                        />
                                    </Field>
                                    <Field label="Spent">
                                        <input
                                            type="number"
                                            min="0"
                                            step="0.01"
                                            value={budget.spent}
                                            onChange={(event) =>
                                                setDrafts((current) =>
                                                    current.map((item, itemIndex) =>
                                                        itemIndex === index ? { ...item, spent: event.target.value } : item
                                                    )
                                                )
                                            }
                                            className={fieldClassName}
                                        />
                                    </Field>
                                    <button
                                        type="button"
                                        onClick={() => void saveBudget(budget)}
                                        disabled={pending}
                                        className="btn-accent mt-2 rounded-full px-4 py-3 text-sm font-semibold transition disabled:opacity-50"
                                    >
                                        Update budget
                                    </button>
                                </div>
                            ) : null}
                        </div>
                    );
                })}
            </div>
        </div>
    );
}

function Field({ label, children }: { label: string; children: ReactNode }) {
    return (
        <label className="grid gap-2">
            <span className="text-sm font-semibold text-slate-600">{label}</span>
            {children}
        </label>
    );
}

function BudgetStat({ label, value }: { label: string; value: string }) {
    return (
        <div className="surface-soft rounded-[20px] px-4 py-3">
            <p className="text-xs font-semibold uppercase tracking-[0.16em] text-slate-500">{label}</p>
            <p className="mt-2 text-lg font-semibold text-slate-950">{value}</p>
        </div>
    );
}

const fieldClassName =
    "rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm text-slate-950 outline-none transition focus:border-emerald-500 focus:ring-2 focus:ring-emerald-100";
