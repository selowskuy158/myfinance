import { AuthForm } from "@/components/auth-form";
import { PageHeader } from "@/components/page-header";

export const dynamic = "force-dynamic";

export default function LoginPage() {
    return (
        <div className="pb-10">
            <PageHeader
                eyebrow="Authentication"
                title="Start with a fresh finance workspace."
                description="Create an account to save your own transactions, budgets, goals, and AI coaching history. New accounts begin at zero so the app is ready for real input."
            />
            <AuthForm />
        </div>
    );
}
