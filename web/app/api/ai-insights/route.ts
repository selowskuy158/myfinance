import { NextResponse } from "next/server";

import { handleApiError, serializeInsight } from "@/lib/api";
import { getPrimaryUser } from "@/lib/data";

export async function GET() {
    try {
        const user = await getPrimaryUser({ requireAuth: true });
        return NextResponse.json(user.insights.map(serializeInsight));
    } catch (error) {
        return handleApiError(error, "Unable to load AI insights right now.");
    }
}
