import { NextResponse } from "next/server";

import { getAuthenticatedUser } from "@/lib/auth";

export const runtime = "nodejs";

export async function GET() {
    const user = await getAuthenticatedUser();

    if (!user) {
        return NextResponse.json({ authenticated: false }, { status: 401 });
    }

    return NextResponse.json({
        authenticated: true,
        user: {
            id: user.id,
            name: user.name ?? user.email.split("@")[0],
            email: user.email
        }
    });
}
