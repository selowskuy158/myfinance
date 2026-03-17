export const dynamic = "force-dynamic";

import Link from "next/link";

import { GoalManager } from "@/components/goal-manager";
import { PageHeader } from "@/components/page-header";
import { getDashboardData } from "@/lib/data";

export default async function GoalsPage() {
    const data = await getDashboardData();
    const canEdit = !data.isDemoMode;

    return (
        <div className="pb-10">
            <PageHeader
                eyebrow="Goals"
                title="Turn goals into funded plans."
                description="Savings goals need a timeline, a monthly contribution, and AI guidance that explains the tradeoff in plain English."
                action={
                    canEdit ? (
                        <span className="btn-accent inline-flex rounded-full px-5 py-3 text-sm font-semibold">
                            Editing enabled
                        </span>
                    ) : (
                        <Link
                            href="/login"
                            className="btn-accent inline-flex rounded-full px-5 py-3 text-sm font-semibold transition"
                        >
                            Sign in to edit
                        </Link>
                    )
                }
            />

            <GoalManager items={data.goalsSummary} canEdit={canEdit} />
        </div>
    );
}
