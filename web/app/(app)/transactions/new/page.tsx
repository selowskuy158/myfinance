import { Card } from "@/components/card";
import { PageHeader } from "@/components/page-header";
import { TransactionForm } from "@/components/transaction-form";

export default function NewTransactionPage() {
    return (
        <div className="pb-10">
            <PageHeader
                eyebrow="New transaction"
                title="Capture a new money movement."
                description="The fastest path in the app. Add income or spend, tag it, and keep your dashboards and AI guidance current."
            />

            <Card>
                <TransactionForm />
            </Card>
        </div>
    );
}
