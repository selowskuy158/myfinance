import { NextResponse } from "next/server";

import { handleApiError } from "@/lib/api";
import { requireAuthenticatedUser } from "@/lib/auth";
import { generateAIStrategy } from "@/lib/ai/engine";

export async function GET() {
    try {
        await requireAuthenticatedUser();
        const strategy = await generateAIStrategy({ preferLive: true });
        return NextResponse.json(strategy);
    } catch (error) {
        return handleApiError(error, "Unable to load the AI strategy right now.");
    }
}
