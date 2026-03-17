"use client";

import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";

export function AuthForm() {
    const router = useRouter();
    const [mode, setMode] = useState<"login" | "signup">("signup");
    const [pending, startTransition] = useTransition();
    const [error, setError] = useState<string | null>(null);
    const [form, setForm] = useState({
        name: "",
        email: "",
        password: ""
    });

    function submit(event: React.FormEvent<HTMLFormElement>) {
        event.preventDefault();
        setError(null);

        startTransition(async () => {
            try {
                const response = await fetch("/api/auth/login", {
                    method: "POST",
                    headers: {
                        "Content-Type": "application/json"
                    },
                    body: JSON.stringify({
                        mode,
                        email: form.email,
                        password: form.password,
                        ...(mode === "signup" ? { name: form.name } : {})
                    })
                });

                const data = (await response.json()) as { error?: string };

                if (!response.ok) {
                    setError(data.error ?? "Unable to continue.");
                    return;
                }

                router.push("/");
                router.refresh();
            } catch {
                setError("Authentication failed unexpectedly. Check the server and try again.");
            }
        });
    }

    return (
        <div className="mx-auto max-w-md rounded-[32px] border border-white/70 bg-white/90 p-6 shadow-[0_24px_80px_-36px_rgba(0,0,0,0.2)]">
            <div className="mb-6 flex rounded-full bg-slate-100 p-1">
                <button
                    type="button"
                    onClick={() => setMode("signup")}
                    className={`flex-1 rounded-full px-4 py-2 text-sm font-semibold ${
                        mode === "signup" ? "btn-primary" : "text-muted-soft"
                    }`}
                >
                    Create account
                </button>
                <button
                    type="button"
                    onClick={() => setMode("login")}
                    className={`flex-1 rounded-full px-4 py-2 text-sm font-semibold ${
                        mode === "login" ? "btn-primary" : "text-muted-soft"
                    }`}
                >
                    Sign in
                </button>
            </div>

            <form onSubmit={submit} className="space-y-4">
                {mode === "signup" ? (
                    <input
                        required
                        autoComplete="name"
                        value={form.name}
                        onChange={(event) => setForm((current) => ({ ...current, name: event.target.value }))}
                        placeholder="Your name"
                        className="w-full rounded-3xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                    />
                ) : null}
                <input
                    required
                    type="email"
                    autoComplete="email"
                    value={form.email}
                    onChange={(event) => setForm((current) => ({ ...current, email: event.target.value }))}
                    placeholder="Email"
                    className="w-full rounded-3xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                />
                <input
                    required
                    type="password"
                    minLength={8}
                    autoComplete={mode === "signup" ? "new-password" : "current-password"}
                    value={form.password}
                    onChange={(event) => setForm((current) => ({ ...current, password: event.target.value }))}
                    placeholder="Password"
                    className="w-full rounded-3xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                />

                {error ? <p className="text-sm font-medium text-rose-600">{error}</p> : null}

                <button
                    type="submit"
                    disabled={pending}
                    className="btn-primary w-full rounded-full px-5 py-3 text-sm font-semibold transition disabled:opacity-50"
                >
                    {pending ? "Loading..." : mode === "signup" ? "Create fresh workspace" : "Sign in"}
                </button>
            </form>
        </div>
    );
}
