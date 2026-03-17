import { NextResponse } from "next/server";

import { hasLiveAIProvider } from "@/lib/ai/provider";
import { prisma } from "@/lib/prisma";

export const runtime = "nodejs";

export async function GET() {
    const checks = {
        database: false,
        ai: hasLiveAIProvider()
    };

    try {
        await prisma.$queryRaw`SELECT 1`;
        checks.database = true;
    } catch {
        return NextResponse.json(
            {
                ok: false,
                service: "myfinance-web",
                checks
            },
            { status: 503 }
        );
    }

    return NextResponse.json({
        ok: true,
        service: "myfinance-web",
        checks
    });
}
