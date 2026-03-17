import { NextResponse } from "next/server";
import { GoalStatus } from "@prisma/client";
import { z } from "zod";

import { handleApiError, parseJsonBody, serializeGoal } from "@/lib/api";
import { requireAuthenticatedUser } from "@/lib/auth";
import { parseCalendarDate } from "@/lib/calendar";
import { getPrimaryUser } from "@/lib/data";
import { prisma } from "@/lib/prisma";

const goalSchema = z.object({
    id: z.string().optional(),
    title: z.string().trim().min(2).max(120),
    targetAmount: z.number().finite().positive(),
    currentAmount: z.number().finite().min(0),
    monthlyContribution: z.number().finite().min(0),
    targetDate: z.string().trim().regex(/^\d{4}-\d{2}-\d{2}$/),
    status: z.nativeEnum(GoalStatus)
});

export async function GET() {
    try {
        const user = await getPrimaryUser({ requireAuth: true });
        return NextResponse.json(user.goals.map(serializeGoal));
    } catch (error) {
        return handleApiError(error, "Unable to load goals right now.");
    }
}

export async function POST(request: Request) {
    try {
        const payload = await parseJsonBody(request, goalSchema, "Invalid goal payload.");
        const sessionUser = await requireAuthenticatedUser();

        const targetDate = parseCalendarDate(payload.targetDate);

        if (!targetDate) {
            return NextResponse.json({ error: "Invalid target date." }, { status: 400 });
        }

        const existing = payload.id
            ? await prisma.goal.findFirst({
                  where: {
                      id: payload.id,
                      userId: sessionUser.id
                  }
              })
            : null;

        const goal = existing
            ? await prisma.goal.update({
                  where: { id: existing.id },
                  data: {
                      title: payload.title,
                      targetAmount: payload.targetAmount,
                      currentAmount: payload.currentAmount,
                      monthlyContribution: payload.monthlyContribution,
                      targetDate,
                      status: payload.status
                  }
              })
            : await prisma.goal.create({
                  data: {
                      userId: sessionUser.id,
                      title: payload.title,
                      targetAmount: payload.targetAmount,
                      currentAmount: payload.currentAmount,
                      monthlyContribution: payload.monthlyContribution,
                      targetDate,
                      status: payload.status
                  }
              });

        return NextResponse.json(serializeGoal(goal), { status: existing ? 200 : 201 });
    } catch (error) {
        return handleApiError(error, "Unable to save goal right now.");
    }
}
