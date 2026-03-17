"use client";

import { useRouter } from "next/navigation";
import { FormEvent, ReactNode, useEffect, useMemo, useState, useTransition } from "react";

import { expenseCategories, incomeCategories } from "@/lib/finance";

export function TransactionForm() {
    const router = useRouter();
    const [pending, startTransition] = useTransition();
    const [error, setError] = useState<string | null>(null);
    const [form, setForm] = useState({
        name: "",
        merchant: "",
        amount: "",
        type: "EXPENSE",
        category: "Groceries",
        occurredAt: new Date().toISOString().slice(0, 10),
        notes: ""
    });
    const availableCategories = useMemo(
        () => (form.type === "INCOME" ? incomeCategories : expenseCategories),
        [form.type]
    );

    useEffect(() => {
        if (!availableCategories.includes(form.category)) {
            setForm((current) => ({
                ...current,
                category: availableCategories[0] ?? current.category
            }));
        }
    }, [availableCategories, form.category]);

    async function handleSubmit(event: FormEvent<HTMLFormElement>) {
        event.preventDefault();
        setError(null);

        startTransition(async () => {
            try {
                const response = await fetch("/api/transactions", {
                    method: "POST",
                    headers: {
                        "Content-Type": "application/json"
                    },
                    body: JSON.stringify({
                        ...form,
                        amount: Number(form.amount)
                    })
                });

                if (!response.ok) {
                    const data = (await response.json()) as { error?: string };
                    setError(data.error ?? "Unable to add transaction.");
                    return;
                }

                router.push("/transactions");
                router.refresh();
            } catch {
                setError("Unable to add transaction right now. Check your connection and try again.");
            }
        });
    }

    return (
        <form onSubmit={handleSubmit} className="grid gap-4">
            <div className="grid gap-4 md:grid-cols-2">
                <Field label="Name">
                    <input
                        required
                        value={form.name}
                        onChange={(event) => setForm((current) => ({ ...current, name: event.target.value }))}
                        className="w-full rounded-2xl border border-slate-200 bg-white px-4 py-3 outline-none transition focus:border-emerald-500"
                        placeholder="Mortgage, salary, groceries..."
                    />
                </Field>

                <Field label="Merchant">
                    <input
                        value={form.merchant}
                        onChange={(event) => setForm((current) => ({ ...current, merchant: event.target.value }))}
                        className="w-full rounded-2xl border border-slate-200 bg-white px-4 py-3 outline-none transition focus:border-emerald-500"
                        placeholder="Optional merchant name"
                    />
                </Field>
            </div>

            <div className="grid gap-4 md:grid-cols-3">
                <Field label="Amount">
                    <input
                        required
                        type="number"
                        min="0"
                        step="0.01"
                        inputMode="decimal"
                        value={form.amount}
                        onChange={(event) => setForm((current) => ({ ...current, amount: event.target.value }))}
                        className="w-full rounded-2xl border border-slate-200 bg-white px-4 py-3 outline-none transition focus:border-emerald-500"
                        placeholder="0.00"
                    />
                </Field>

                <Field label="Type">
                    <select
                        value={form.type}
                        onChange={(event) =>
                            setForm((current) => ({
                                ...current,
                                type: event.target.value,
                                category: event.target.value === "INCOME" ? incomeCategories[0] : expenseCategories[0]
                            }))
                        }
                        className="w-full rounded-2xl border border-slate-200 bg-white px-4 py-3 outline-none transition focus:border-emerald-500"
                    >
                        <option value="EXPENSE">Expense</option>
                        <option value="INCOME">Income</option>
                    </select>
                </Field>

                <Field label="Category">
                    <select
                        value={form.category}
                        onChange={(event) => setForm((current) => ({ ...current, category: event.target.value }))}
                        className="w-full rounded-2xl border border-slate-200 bg-white px-4 py-3 outline-none transition focus:border-emerald-500"
                    >
                        {availableCategories.map((category) => (
                            <option key={category} value={category}>
                                {category}
                            </option>
                        ))}
                    </select>
                </Field>
            </div>

            <div className="grid gap-4 md:grid-cols-2">
                <Field label="Date">
                    <input
                        required
                        type="date"
                        value={form.occurredAt}
                        max={new Date().toISOString().slice(0, 10)}
                        onChange={(event) => setForm((current) => ({ ...current, occurredAt: event.target.value }))}
                        className="w-full rounded-2xl border border-slate-200 bg-white px-4 py-3 outline-none transition focus:border-emerald-500"
                    />
                </Field>

                <Field label="Notes">
                    <input
                        value={form.notes}
                        onChange={(event) => setForm((current) => ({ ...current, notes: event.target.value }))}
                        className="w-full rounded-2xl border border-slate-200 bg-white px-4 py-3 outline-none transition focus:border-emerald-500"
                        placeholder="Optional context"
                    />
                </Field>
            </div>

            {error ? <p className="text-sm font-medium text-rose-600">{error}</p> : null}

            <div className="flex justify-end">
                <button type="submit" disabled={pending} className="btn-primary rounded-full px-5 py-3 text-sm font-semibold transition disabled:opacity-50">
                    {pending ? "Saving..." : "Add transaction"}
                </button>
            </div>
        </form>
    );
}

function Field({ label, children }: { label: string; children: ReactNode }) {
    return (
        <label className="grid gap-2 text-sm font-medium text-slate-700">
            {label}
            {children}
        </label>
    );
}
