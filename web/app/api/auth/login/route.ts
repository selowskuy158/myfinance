import { NextResponse } from "next/server";
import { z } from "zod";

import { hashPassword, setAuthSession, verifyPassword } from "@/lib/auth";
import { prisma } from "@/lib/prisma";

export const runtime = "nodejs";

function serializeAuthUser(user: { id: string; name: string | null; email: string }) {
    return {
        id: user.id,
        name: user.name ?? user.email.split("@")[0],
        email: user.email
    };
}

const schema = z.object({
    mode: z.enum(["login", "signup"]),
    email: z.string().trim().toLowerCase().email(),
    password: z.string().min(8),
    name: z
        .string()
        .trim()
        .transform((value) => (value.length === 0 ? undefined : value))
        .pipe(z.string().min(2).optional())
        .optional()
});

export async function POST(request: Request) {
    const parsed = schema.safeParse(await request.json());

    if (!parsed.success) {
        return NextResponse.json({ error: "Please enter a valid email and password." }, { status: 400 });
    }

    try {
        const { mode, email, password, name } = parsed.data;

        if (mode === "signup") {
            const existing = await prisma.user.findUnique({
                where: { email }
            });

            if (existing) {
                return NextResponse.json({ error: "An account with this email already exists." }, { status: 409 });
            }

            const user = await prisma.user.create({
                data: {
                    email,
                    name: name || email.split("@")[0],
                    passwordHash: await hashPassword(password),
                    monthlyIncome: 0,
                    monthlySavings: 0,
                    householdSize: 1,
                    debtBalance: 0,
                    debtMonthlyCost: 0
                }
            });

            await setAuthSession(user.id);
            return NextResponse.json({ ok: true, user: serializeAuthUser(user) });
        }

        const user = await prisma.user.findUnique({
            where: { email }
        });

        if (!user?.passwordHash) {
            return NextResponse.json({ error: "Invalid login." }, { status: 401 });
        }

        const valid = await verifyPassword(password, user.passwordHash);

        if (!valid) {
            return NextResponse.json({ error: "Invalid login." }, { status: 401 });
        }

        await setAuthSession(user.id);
        return NextResponse.json({ ok: true, user: serializeAuthUser(user) });
    } catch (error) {
        const message =
            error instanceof Error && error.message.includes("APP_SECRET")
                ? "Authentication is not configured. Set APP_SECRET before signing in."
                : "Authentication requires a working database connection.";

        return NextResponse.json({ error: message }, { status: 503 });
    }
}
