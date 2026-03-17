"use client";

import { GoalStatus } from "@prisma/client";
import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";

import { formatCurrency, formatDate, formatPercent } from "@/lib/format";

type GoalItem = {
    id: string;
    title: string;
    targetValue: number;
    currentValue: number;
    monthlyContributionValue: number;
    targetDate: string | Date;
    status: GoalStatus;
    progress: number;
    tone: "emerald" | "amber" | "slate";
};

type GoalDraft = {
    id?: string;
    title: string;
    targetAmount: string;
    currentAmount: string;
    monthlyContribution: string;
    targetDate: string;
    status: GoalStatus;
};

export function GoalManager({ items, canEdit }: { items: GoalItem[]; canEdit: boolean }) {
    const router = useRouter();
    const [pending, startTransition] = useTransition();
    const [error, setError] = useState<string | null>(null);
    const [drafts, setDrafts] = useState<GoalDraft[]>(
        items.map((item) => ({
            id: item.id,
            title: item.title,
            targetAmount: String(item.targetValue),
            currentAmount: String(item.currentValue),
            monthlyContribution: String(item.monthlyContributionValue),
            targetDate: new Date(item.targetDate).toISOString().slice(0, 10),
            status: item.status
        }))
    );
    const [newGoal, setNewGoal] = useState<GoalDraft>({
        title: "",
        targetAmount: "",
        currentAmount: "",
        monthlyContribution: "",
        targetDate: "",
        status: GoalStatus.ON_TRACK
    });

    async function saveGoal(payload: {
        id?: string;
        title: string;
        targetAmount: string;
        currentAmount: string;
        monthlyContribution: string;
        targetDate: string;
        status: GoalStatus;
    }) {
        setError(null);

        startTransition(async () => {
            try {
                const response = await fetch("/api/goals", {
                    method: "POST",
                    headers: {
                        "Content-Type": "application/json"
                    },
                    body: JSON.stringify({
                        id: payload.id,
                        title: payload.title,
                        targetAmount: Number(payload.targetAmount || 0),
                        currentAmount: Number(payload.currentAmount || 0),
                        monthlyContribution: Number(payload.monthlyContribution || 0),
                        targetDate: payload.targetDate,
                        status: payload.status
                    })
                });

                const data = (await response.json()) as { error?: string };

                if (!response.ok) {
                    setError(data.error ?? "Unable to save goal.");
                    return;
                }

                setNewGoal({
                    title: "",
                    targetAmount: "",
                    currentAmount: "",
                    monthlyContribution: "",
                    targetDate: "",
                    status: GoalStatus.ON_TRACK
                });
                router.refresh();
            } catch {
                setError("Unable to save goal right now.");
            }
        });
    }

    return (
        <div className="space-y-5">
            {canEdit ? (
                <div className="rounded-[28px] border border-emerald-200 bg-emerald-50/80 p-5">
                    <div className="flex items-start justify-between gap-4">
                        <div>
                            <p className="text-sm font-medium text-emerald-700">Goal editor</p>
                            <h2 className="mt-1 text-2xl font-semibold tracking-tight text-slate-950">Create or update a goal</h2>
                        </div>
                        <button
                            type="button"
                            onClick={() => void saveGoal(newGoal)}
                            disabled={pending}
                            className="btn-primary rounded-full px-5 py-3 text-sm font-semibold transition disabled:opacity-50"
                        >
                            {pending ? "Saving..." : "Save goal"}
                        </button>
                    </div>

                    <div className="mt-5 grid gap-3 md:grid-cols-3">
                        <input
                            placeholder="Goal title"
                            value={newGoal.title}
                            onChange={(event) => setNewGoal((current) => ({ ...current, title: event.target.value }))}
                            className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                        />
                        <input
                            type="number"
                            min="0"
                            step="0.01"
                            placeholder="Target amount"
                            value={newGoal.targetAmount}
                            onChange={(event) => setNewGoal((current) => ({ ...current, targetAmount: event.target.value }))}
                            className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                        />
                        <input
                            type="number"
                            min="0"
                            step="0.01"
                            placeholder="Current amount"
                            value={newGoal.currentAmount}
                            onChange={(event) => setNewGoal((current) => ({ ...current, currentAmount: event.target.value }))}
                            className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                        />
                        <input
                            type="number"
                            min="0"
                            step="0.01"
                            placeholder="Monthly contribution"
                            value={newGoal.monthlyContribution}
                            onChange={(event) => setNewGoal((current) => ({ ...current, monthlyContribution: event.target.value }))}
                            className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                        />
                        <input
                            type="date"
                            value={newGoal.targetDate}
                            onChange={(event) => setNewGoal((current) => ({ ...current, targetDate: event.target.value }))}
                            className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                        />
                        <select
                            value={newGoal.status}
                            onChange={(event) =>
                                setNewGoal((current) => ({ ...current, status: event.target.value as GoalStatus }))
                            }
                            className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                        >
                            {Object.values(GoalStatus).map((status) => (
                                <option key={status} value={status}>
                                    {status.replace("_", " ")}
                                </option>
                            ))}
                        </select>
                    </div>
                </div>
            ) : null}

            {error ? <p className="text-sm font-medium text-rose-600">{error}</p> : null}

            <div className="grid gap-4 lg:grid-cols-2">
                {items.map((goal, index) => (
                    <div key={goal.id} className="rounded-[28px] border border-white/60 bg-white/85 p-6 shadow-[0_20px_60px_-28px_rgba(16,24,40,0.28)]">
                        <div className="flex items-start justify-between">
                            <div>
                                <p className="text-sm font-medium text-slate-500">{goal.status.replace("_", " ")}</p>
                                <h3 className="mt-1 text-3xl font-semibold tracking-tight text-slate-950">{goal.title}</h3>
                            </div>
                            <span
                                className={`rounded-full px-3 py-1 text-xs font-semibold ${
                                    goal.tone === "emerald"
                                        ? "bg-emerald-100 text-emerald-700"
                                        : goal.tone === "amber"
                                          ? "bg-amber-100 text-amber-700"
                                          : "bg-slate-200 text-slate-700"
                                }`}
                            >
                                {formatPercent(goal.progress)}
                            </span>
                        </div>

                        <div className="mt-5 h-3 overflow-hidden rounded-full bg-slate-200">
                            <div
                                className={`h-full rounded-full ${
                                    goal.tone === "emerald"
                                        ? "bg-emerald-500"
                                        : goal.tone === "amber"
                                          ? "bg-amber-500"
                                          : "bg-slate-500"
                                }`}
                                style={{ width: `${Math.min(goal.progress, 100)}%` }}
                            />
                        </div>

                        {canEdit ? (
                            <div className="mt-5 grid gap-3">
                                <input
                                    value={drafts[index]?.title ?? ""}
                                    onChange={(event) =>
                                        setDrafts((current) =>
                                            current.map((item, itemIndex) =>
                                                itemIndex === index ? { ...item, title: event.target.value } : item
                                            )
                                        )
                                    }
                                    className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                                />
                                <div className="grid gap-3 md:grid-cols-2">
                                    <input
                                        type="number"
                                        min="0"
                                        step="0.01"
                                        value={drafts[index]?.targetAmount ?? ""}
                                        onChange={(event) =>
                                            setDrafts((current) =>
                                                current.map((item, itemIndex) =>
                                                    itemIndex === index ? { ...item, targetAmount: event.target.value } : item
                                                )
                                            )
                                        }
                                        className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                                    />
                                    <input
                                        type="number"
                                        min="0"
                                        step="0.01"
                                        value={drafts[index]?.currentAmount ?? ""}
                                        onChange={(event) =>
                                            setDrafts((current) =>
                                                current.map((item, itemIndex) =>
                                                    itemIndex === index ? { ...item, currentAmount: event.target.value } : item
                                                )
                                            )
                                        }
                                        className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                                    />
                                </div>
                                <div className="grid gap-3 md:grid-cols-2">
                                    <input
                                        type="number"
                                        min="0"
                                        step="0.01"
                                        value={drafts[index]?.monthlyContribution ?? ""}
                                        onChange={(event) =>
                                            setDrafts((current) =>
                                                current.map((item, itemIndex) =>
                                                    itemIndex === index
                                                        ? { ...item, monthlyContribution: event.target.value }
                                                        : item
                                                )
                                            )
                                        }
                                        className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                                    />
                                    <input
                                        type="date"
                                        value={drafts[index]?.targetDate ?? ""}
                                        onChange={(event) =>
                                            setDrafts((current) =>
                                                current.map((item, itemIndex) =>
                                                    itemIndex === index ? { ...item, targetDate: event.target.value } : item
                                                )
                                            )
                                        }
                                        className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                                    />
                                </div>
                                <select
                                    value={drafts[index]?.status ?? GoalStatus.ON_TRACK}
                                    onChange={(event) =>
                                        setDrafts((current) =>
                                            current.map((item, itemIndex) =>
                                                itemIndex === index
                                                    ? { ...item, status: event.target.value as GoalStatus }
                                                    : item
                                            )
                                        )
                                    }
                                    className="rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                                >
                                    {Object.values(GoalStatus).map((status) => (
                                        <option key={status} value={status}>
                                            {status.replace("_", " ")}
                                        </option>
                                    ))}
                                </select>
                                <button
                                    type="button"
                                    onClick={() => void saveGoal(drafts[index])}
                                    disabled={pending}
                                    className="btn-accent rounded-full px-4 py-3 text-sm font-semibold transition disabled:opacity-50"
                                >
                                    Update goal
                                </button>
                            </div>
                        ) : (
                            <div className="mt-5 grid gap-3 text-sm md:grid-cols-3">
                                <Metric label="Current" value={formatCurrency(goal.currentValue)} />
                                <Metric label="Target" value={formatCurrency(goal.targetValue)} />
                                <Metric label="Target date" value={formatDate(goal.targetDate)} />
                            </div>
                        )}
                    </div>
                ))}
            </div>
        </div>
    );
}

function Metric({ label, value }: { label: string; value: string }) {
    return (
        <div className="rounded-3xl bg-slate-50 px-4 py-4">
            <p className="text-slate-500">{label}</p>
            <p className="mt-1 font-semibold text-slate-950">{value}</p>
        </div>
    );
}
