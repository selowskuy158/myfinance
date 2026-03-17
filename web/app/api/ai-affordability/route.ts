import { NextResponse } from "next/server";
import { z } from "zod";

import { handleApiError, parseJsonBody } from "@/lib/api";
import { analyzeAffordability } from "@/lib/ai/engine";

const schema = z.object({
    itemName: z.string().min(2),
    itemCost: z.number().positive(),
    paymentType: z.enum(["one_time", "monthly"])
});

export async function POST(request: Request) {
    try {
        const payload = await parseJsonBody(request, schema, "Invalid affordability request.");
        const result = await analyzeAffordability(payload);
        return NextResponse.json(result);
    } catch (error) {
        return handleApiError(error, "Unable to analyze affordability right now.");
    }
}
