import { TransactionType } from "@prisma/client";
import { NextResponse } from "next/server";
import { z } from "zod";

import { handleApiError, parseJsonBody, serializeTransaction } from "@/lib/api";
import { requireAuthenticatedUser } from "@/lib/auth";
import { parseCalendarDate } from "@/lib/calendar";
import { prisma } from "@/lib/prisma";

const transactionSchema = z.object({
    name: z.string().trim().min(2),
    merchant: z.string().trim().max(120).optional().nullable(),
    amount: z.number().finite().positive(),
    type: z.nativeEnum(TransactionType),
    category: z.string().trim().min(2).max(60),
    occurredAt: z.string().trim().refine((value) => parseCalendarDate(value) !== null, "Invalid date."),
    notes: z.string().trim().max(500).optional().nullable()
});

export async function PATCH(request: Request, context: { params: Promise<{ id: string }> }) {
    try {
        const payload = await parseJsonBody(request, transactionSchema, "Invalid transaction payload.");
        const sessionUser = await requireAuthenticatedUser();
        const { id } = await context.params;

        const occurredAt = parseCalendarDate(payload.occurredAt);
        if (!occurredAt) {
            return NextResponse.json({ error: "Invalid transaction date." }, { status: 400 });
        }

        const existing = await prisma.transaction.findFirst({
            where: {
                id,
                userId: sessionUser.id
            }
        });

        if (!existing) {
            return NextResponse.json({ error: "Transaction not found." }, { status: 404 });
        }

        const transaction = await prisma.transaction.update({
            where: { id },
            data: {
                name: payload.name,
                merchant: payload.merchant || null,
                amount: payload.amount,
                type: payload.type,
                category: payload.category,
                occurredAt,
                notes: payload.notes || null
            }
        });

        return NextResponse.json(serializeTransaction(transaction));
    } catch (error) {
        return handleApiError(error, "Unable to update transaction right now.");
    }
}

export async function DELETE(_: Request, context: { params: Promise<{ id: string }> }) {
    try {
        const sessionUser = await requireAuthenticatedUser();
        const { id } = await context.params;

        const existing = await prisma.transaction.findFirst({
            where: {
                id,
                userId: sessionUser.id
            }
        });

        if (!existing) {
            return NextResponse.json({ error: "Transaction not found." }, { status: 404 });
        }

        await prisma.transaction.delete({
            where: { id }
        });

        return NextResponse.json({ ok: true });
    } catch (error) {
        return handleApiError(error, "Unable to delete transaction right now.");
    }
}
