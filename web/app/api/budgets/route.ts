import { NextResponse } from "next/server";
import { z } from "zod";

import { conflict, handleApiError, parseJsonBody, serializeBudget } from "@/lib/api";
import { requireAuthenticatedUser } from "@/lib/auth";
import { parseMonthInput } from "@/lib/calendar";
import { getPrimaryUser } from "@/lib/data";
import { prisma } from "@/lib/prisma";

const budgetSchema = z.object({
    id: z.string().optional(),
    category: z.string().trim().min(2).max(60),
    allocated: z.number().finite().min(0),
    spent: z.number().finite().min(0),
    month: z.string().trim().regex(/^\d{4}-\d{2}$/)
});

export async function GET() {
    try {
        const user = await getPrimaryUser({ requireAuth: true });
        return NextResponse.json(user.budgets.map(serializeBudget));
    } catch (error) {
        return handleApiError(error, "Unable to load budgets right now.");
    }
}

export async function POST(request: Request) {
    try {
        const payload = await parseJsonBody(request, budgetSchema, "Invalid budget payload.");
        const sessionUser = await requireAuthenticatedUser();

        const month = parseMonthInput(payload.month);

        if (!month) {
            return NextResponse.json({ error: "Invalid budget month." }, { status: 400 });
        }

        const existingById = payload.id
            ? await prisma.budget.findFirst({
                  where: {
                      id: payload.id,
                      userId: sessionUser.id
                  }
              })
            : null;
        const existingByCategoryMonth =
            !existingById
                ? await prisma.budget.findFirst({
                      where: {
                          userId: sessionUser.id,
                          category: payload.category,
                          month
                      }
                  })
                : null;
        const existing = existingById ?? existingByCategoryMonth;

        if (existingById) {
            const conflictingBudget = await prisma.budget.findFirst({
                where: {
                    userId: sessionUser.id,
                    category: payload.category,
                    month,
                    NOT: {
                        id: existingById.id
                    }
                }
            });

            if (conflictingBudget) {
                throw conflict("A budget for this category and month already exists.");
            }
        }

        const budget = existingById
            ? await prisma.budget.update({
                  where: { id: existingById.id },
                  data: {
                      category: payload.category,
                      allocated: payload.allocated,
                      spent: payload.spent,
                      month
                  }
              })
            : await prisma.budget.upsert({
                  where: {
                      userId_category_month: {
                          userId: sessionUser.id,
                          category: payload.category,
                          month
                      }
                  },
                  update: {
                      allocated: payload.allocated,
                      spent: payload.spent
                  },
                  create: {
                      userId: sessionUser.id,
                      category: payload.category,
                      allocated: payload.allocated,
                      spent: payload.spent,
                      month
                  }
              });

        return NextResponse.json(serializeBudget(budget), { status: existing ? 200 : 201 });
    } catch (error) {
        return handleApiError(error, "Unable to save budget right now.");
    }
}
