import { NextResponse } from "next/server";
import { z } from "zod";

import { handleApiError, parseJsonBody } from "@/lib/api";
import { requireAuthenticatedUser } from "@/lib/auth";
import { parseCalendarDate, parseMonthInput } from "@/lib/calendar";
import { prisma } from "@/lib/prisma";

const profileSchema = z.object({
    wages: z.number().finite().min(0),
    sideIncome: z.number().finite().min(0),
    mortgage: z.number().finite().min(0),
    carLease: z.number().finite().min(0),
    groceries: z.number().finite().min(0),
    utilities: z.number().finite().min(0),
    lifestyle: z.number().finite().min(0),
    mortgageDueDate: z.string().trim().regex(/^\d{4}-\d{2}-\d{2}$/),
    carLeaseDueDate: z.string().trim().regex(/^\d{4}-\d{2}-\d{2}$/),
    referenceMonth: z.string().trim().regex(/^\d{4}-\d{2}$/)
});

function serializeProfile(user: {
    wages: number | { toString(): string };
    sideIncome: number | { toString(): string };
    mortgage: number | { toString(): string };
    carLease: number | { toString(): string };
    groceries: number | { toString(): string };
    utilities: number | { toString(): string };
    lifestyleBudget: number | { toString(): string };
    mortgageDueDate: Date | null;
    carLeaseDueDate: Date | null;
    referenceMonth: Date | null;
}) {
    return {
        wagesValue: Number(user.wages),
        sideIncomeValue: Number(user.sideIncome),
        mortgageValue: Number(user.mortgage),
        carLeaseValue: Number(user.carLease),
        groceriesValue: Number(user.groceries),
        utilitiesValue: Number(user.utilities),
        lifestyleValue: Number(user.lifestyleBudget),
        mortgageDueDate: user.mortgageDueDate?.toISOString() ?? null,
        carLeaseDueDate: user.carLeaseDueDate?.toISOString() ?? null,
        referenceMonth: user.referenceMonth?.toISOString() ?? null
    };
}

export async function GET() {
    try {
        const user = await requireAuthenticatedUser();
        return NextResponse.json(serializeProfile(user));
    } catch (error) {
        return handleApiError(error, "Unable to load profile data right now.");
    }
}

export async function PUT(request: Request) {
    try {
        const payload = await parseJsonBody(request, profileSchema, "Invalid planner payload.");
        const sessionUser = await requireAuthenticatedUser();

        const mortgageDueDate = parseCalendarDate(payload.mortgageDueDate);
        const carLeaseDueDate = parseCalendarDate(payload.carLeaseDueDate);
        const referenceMonth = parseMonthInput(payload.referenceMonth);

        if (!mortgageDueDate || !carLeaseDueDate || !referenceMonth) {
            return NextResponse.json({ error: "Invalid planner dates." }, { status: 400 });
        }

        const updated = await prisma.user.update({
            where: { id: sessionUser.id },
            data: {
                wages: payload.wages,
                sideIncome: payload.sideIncome,
                mortgage: payload.mortgage,
                carLease: payload.carLease,
                groceries: payload.groceries,
                utilities: payload.utilities,
                lifestyleBudget: payload.lifestyle,
                mortgageDueDate,
                carLeaseDueDate,
                referenceMonth
            }
        });

        return NextResponse.json(serializeProfile(updated));
    } catch (error) {
        return handleApiError(error, "Unable to save profile data right now.");
    }
}
