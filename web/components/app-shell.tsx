"use client";

import type { Route } from "next";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { BarChart3, BrainCircuit, Goal, LayoutDashboard, LogIn, LogOut, ReceiptText, Wallet } from "lucide-react";
import { ReactNode, useTransition } from "react";

import { cn } from "@/lib/utils";

const navigation: ReadonlyArray<{ href: Route; label: string; icon: typeof LayoutDashboard }> = [
    { href: "/", label: "Dashboard", icon: LayoutDashboard },
    { href: "/transactions", label: "Transactions", icon: ReceiptText },
    { href: "/budgets", label: "Budgets", icon: BarChart3 },
    { href: "/goals", label: "Goals", icon: Goal },
    { href: "/ai-coach", label: "AI Coach", icon: BrainCircuit }
];

export function AppShell({
    children,
    currentUser
}: {
    children: ReactNode;
    currentUser: { name: string | null; email: string } | null;
}) {
    const pathname = usePathname();
    const router = useRouter();
    const [pendingLogout, startLogout] = useTransition();

    function handleLogout() {
        startLogout(async () => {
            await fetch("/api/auth/logout", { method: "POST" });
            router.push("/login");
            router.refresh();
        });
    }

    return (
        <div className="min-h-screen bg-[radial-gradient(circle_at_top,rgba(38,208,124,0.15),transparent_32%),linear-gradient(180deg,#f5f7f3_0%,#eef2ec_100%)] text-slate-950">
            <div className="mx-auto flex min-h-screen max-w-7xl flex-col px-4 py-4 sm:px-6 lg:flex-row lg:gap-6 lg:px-8">
                <aside className="panel-dark mb-4 rounded-[32px] border border-white/8 px-5 py-6 shadow-[0_24px_80px_-36px_rgba(0,0,0,0.9)] lg:sticky lg:top-4 lg:mb-0 lg:h-[calc(100vh-2rem)] lg:w-72">
                    <div className="mb-10 flex items-center gap-3">
                        <div className="flex size-11 items-center justify-center rounded-2xl bg-emerald-400/15 text-emerald-300">
                            <Wallet className="size-5" />
                        </div>
                        <div>
                            <p className="font-[var(--font-sora)] text-2xl font-semibold tracking-[-0.05em]">MyFinance</p>
                            <p className="text-on-dark-soft text-sm">AI personal CFO</p>
                        </div>
                    </div>

                    <nav className="space-y-2">
                        {navigation.map((item) => {
                            const Icon = item.icon;
                            const active = pathname === item.href;

                            return (
                                <Link
                                    key={item.href}
                                    href={item.href}
                                    className={cn(
                                        "flex items-center gap-3 rounded-2xl px-4 py-3 text-sm font-medium transition",
                                        active
                                            ? "bg-white text-slate-950 shadow-[0_18px_40px_-24px_rgba(255,255,255,0.7)]"
                                            : "text-on-dark-muted hover:bg-white/10 hover:text-white"
                                    )}
                                >
                                    <Icon className="size-4" />
                                    {item.label}
                                </Link>
                            );
                        })}
                    </nav>

                    {currentUser ? (
                        <div className="mt-10 space-y-4">
                            <div className="rounded-[26px] border border-emerald-400/15 bg-white/6 p-4">
                                <p className="text-sm font-semibold text-emerald-300">Signed in</p>
                                <p className="mt-2 text-sm font-medium text-white">
                                    {currentUser.name || currentUser.email}
                                </p>
                                <p className="text-on-dark-soft mt-1 text-sm leading-6">{currentUser.email}</p>
                            </div>

                            <button
                                type="button"
                                onClick={handleLogout}
                                disabled={pendingLogout}
                                className="text-on-dark-strong flex w-full items-center justify-center gap-2 rounded-2xl border border-white/10 bg-white/6 px-4 py-3 text-sm font-medium transition hover:bg-white/10 disabled:opacity-50"
                            >
                                <LogOut className="size-4" />
                                {pendingLogout ? "Signing out..." : "Sign out"}
                            </button>
                        </div>
                    ) : (
                        <div className="mt-10 space-y-4">
                            <Link
                                href="/login"
                                className={cn(
                                    "flex items-center gap-3 rounded-2xl px-4 py-3 text-sm font-medium transition",
                                        pathname === "/login"
                                            ? "bg-white text-slate-950"
                                            : "text-on-dark-muted border border-white/10 bg-white/6 hover:bg-white/10 hover:text-white"
                                )}
                            >
                                <LogIn className="size-4" />
                                Login
                            </Link>

                            <div className="rounded-[26px] border border-white/10 bg-white/6 p-4">
                                <p className="text-sm font-semibold">Account setup</p>
                                <p className="text-on-dark-soft mt-2 text-sm leading-6">
                                    Create an account from the Login screen to save real budgets, goals, transactions, and AI history.
                                </p>
                            </div>
                        </div>
                    )}
                </aside>

                <main className="min-w-0 flex-1">{children}</main>
            </div>
        </div>
    );
}
