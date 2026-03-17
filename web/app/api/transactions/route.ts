import { TransactionType } from "@prisma/client";
import { NextResponse } from "next/server";
import { z } from "zod";

import { handleApiError, parseJsonBody, serializeTransaction } from "@/lib/api";
import { requireAuthenticatedUser } from "@/lib/auth";
import { parseCalendarDate } from "@/lib/calendar";
import { getPrimaryUser } from "@/lib/data";
import { prisma } from "@/lib/prisma";

const transactionSchema = z.object({
    name: z.string().trim().min(2),
    merchant: z.string().trim().max(120).optional().nullable(),
    amount: z.number().finite().positive(),
    type: z.nativeEnum(TransactionType),
    category: z.string().trim().min(2).max(60),
    occurredAt: z
        .string()
        .trim()
        .refine((value) => parseCalendarDate(value) !== null, "Invalid date."),
    notes: z.string().trim().max(500).optional().nullable()
});

export async function GET() {
    try {
        const user = await getPrimaryUser({ requireAuth: true });
        return NextResponse.json(user.transactions.map(serializeTransaction));
    } catch (error) {
        return handleApiError(error, "Unable to load transactions right now.");
    }
}

export async function POST(request: Request) {
    try {
        const payload = await parseJsonBody(request, transactionSchema, "Invalid transaction payload.");
        const sessionUser = await requireAuthenticatedUser();

        const occurredAt = parseCalendarDate(payload.occurredAt);

        if (!occurredAt) {
            return NextResponse.json({ error: "Invalid transaction date." }, { status: 400 });
        }

        const transaction = await prisma.transaction.create({
            data: {
                userId: sessionUser.id,
                name: payload.name,
                merchant: payload.merchant || null,
                amount: payload.amount,
                type: payload.type,
                category: payload.category,
                occurredAt,
                notes: payload.notes || null
            }
        });

        return NextResponse.json(serializeTransaction(transaction), { status: 201 });
    } catch (error) {
        return handleApiError(error, "Database unavailable. Real transaction saving requires a working PostgreSQL connection.");
    }
}
