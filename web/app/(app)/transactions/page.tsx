export const dynamic = "force-dynamic";

import Link from "next/link";

import { Card } from "@/components/card";
import { PageHeader } from "@/components/page-header";
import { getPrimaryUser } from "@/lib/data";
import { formatCurrency, formatDate } from "@/lib/format";

export default async function TransactionsPage() {
    const user = await getPrimaryUser();

    return (
        <div className="pb-10">
            <PageHeader
                eyebrow="Transactions"
                title="Every inflow and outflow, cleanly organized."
                description="Track all activity in one place, keep categories tight, and leave the AI enough structure to give credible recommendations."
                action={
                    <Link
                        href="/transactions/new"
                        className="btn-accent inline-flex rounded-full px-5 py-3 text-sm font-semibold transition"
                    >
                        Add transaction
                    </Link>
                }
            />

            <Card className="overflow-hidden p-0">
                <div className="grid grid-cols-[1.4fr_1fr_0.8fr_0.8fr] gap-4 border-b border-slate-200 px-6 py-4 text-sm font-semibold text-slate-500">
                    <span>Transaction</span>
                    <span>Category</span>
                    <span>Date</span>
                    <span className="text-right">Amount</span>
                </div>

                <div className="divide-y divide-slate-200">
                    {user.transactions.map((transaction) => (
                        <div
                            key={transaction.id}
                            className="grid grid-cols-1 gap-3 px-6 py-5 sm:grid-cols-[1.4fr_1fr_0.8fr_0.8fr] sm:items-center"
                        >
                            <div>
                                <p className="font-semibold text-slate-950">{transaction.name}</p>
                                <p className="text-sm text-slate-500">{transaction.merchant ?? "Manual entry"}</p>
                            </div>
                            <p className="text-sm font-medium text-slate-700">{transaction.category}</p>
                            <p className="text-sm text-slate-500">{formatDate(transaction.occurredAt)}</p>
                            <p
                                className={`text-right text-sm font-semibold ${
                                    transaction.type === "INCOME" ? "text-emerald-600" : "text-slate-950"
                                }`}
                            >
                                {transaction.type === "INCOME" ? "+" : "-"}
                                {formatCurrency(Number(transaction.amount))}
                            </p>
                        </div>
                    ))}
                </div>
            </Card>
        </div>
    );
}
