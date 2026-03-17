import { ReactNode } from "react";

import { AppShell } from "@/components/app-shell";
import { getAuthenticatedUser } from "@/lib/auth";

export default async function ProductLayout({ children }: Readonly<{ children: ReactNode }>) {
    let currentUser: { name: string | null; email: string } | null = null;

    try {
        const user = await getAuthenticatedUser();

        currentUser = user ? { name: user.name, email: user.email } : null;
    } catch {
        currentUser = null;
    }

    return <AppShell currentUser={currentUser}>{children}</AppShell>;
}
