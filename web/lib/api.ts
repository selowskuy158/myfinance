import { CoachMessageRole, GoalStatus, TransactionType } from "@prisma/client";
import { NextResponse } from "next/server";
import { z } from "zod";

export class ApiError extends Error {
    status: number;

    constructor(status: number, message: string) {
        super(message);
        this.status = status;
    }
}

export function badRequest(message: string) {
    return new ApiError(400, message);
}

export function unauthorized(message = "Sign in is required.") {
    return new ApiError(401, message);
}

export function conflict(message: string) {
    return new ApiError(409, message);
}

export async function parseJsonBody<TSchema extends z.ZodTypeAny>(
    request: Request,
    schema: TSchema,
    invalidMessage: string
): Promise<z.infer<TSchema>> {
    let body: unknown;

    try {
        body = await request.json();
    } catch {
        throw badRequest("Invalid JSON body.");
    }

    const parsed = schema.safeParse(body);

    if (!parsed.success) {
        throw badRequest(invalidMessage);
    }

    return parsed.data;
}

export function handleApiError(error: unknown, fallbackMessage: string) {
    if (error instanceof ApiError) {
        return NextResponse.json({ error: error.message }, { status: error.status });
    }

    const message =
        error instanceof Error && error.message.includes("APP_SECRET")
            ? "Authentication is not configured correctly."
            : fallbackMessage;

    return NextResponse.json({ error: message }, { status: 503 });
}

export function serializeTransaction(transaction: {
    id: string;
    userId: string;
    name: string;
    merchant: string | null;
    amount: number | { toString(): string };
    type: TransactionType;
    category: string;
    occurredAt: Date;
    notes: string | null;
    createdAt: Date;
    updatedAt: Date;
}) {
    return {
        id: transaction.id,
        userId: transaction.userId,
        name: transaction.name,
        merchant: transaction.merchant,
        amountValue: Number(transaction.amount),
        type: transaction.type,
        category: transaction.category,
        occurredAt: transaction.occurredAt.toISOString(),
        notes: transaction.notes,
        createdAt: transaction.createdAt.toISOString(),
        updatedAt: transaction.updatedAt.toISOString()
    };
}

export function serializeBudget(budget: {
    id: string;
    userId: string;
    category: string;
    allocated: { toString(): string } | number;
    spent: { toString(): string } | number;
    month: Date;
    createdAt: Date;
    updatedAt: Date;
}) {
    const allocatedValue = Number(budget.allocated);
    const spentValue = Number(budget.spent);

    return {
        id: budget.id,
        userId: budget.userId,
        category: budget.category,
        allocatedValue,
        spentValue,
        usage: allocatedValue === 0 ? 0 : (spentValue / allocatedValue) * 100,
        month: budget.month.toISOString(),
        createdAt: budget.createdAt.toISOString(),
        updatedAt: budget.updatedAt.toISOString()
    };
}

export function serializeGoal(goal: {
    id: string;
    userId: string;
    title: string;
    targetAmount: number | { toString(): string };
    currentAmount: number | { toString(): string };
    monthlyContribution: number | { toString(): string };
    targetDate: Date;
    status: GoalStatus;
    createdAt: Date;
    updatedAt: Date;
}) {
    const targetValue = Number(goal.targetAmount);
    const currentValue = Number(goal.currentAmount);

    return {
        id: goal.id,
        userId: goal.userId,
        title: goal.title,
        targetValue,
        currentValue,
        monthlyContributionValue: Number(goal.monthlyContribution),
        targetDate: goal.targetDate.toISOString(),
        status: goal.status,
        progress: targetValue === 0 ? 0 : (currentValue / targetValue) * 100,
        createdAt: goal.createdAt.toISOString(),
        updatedAt: goal.updatedAt.toISOString()
    };
}

export function serializeInsight(insight: {
    id: string;
    userId: string;
    title: string;
    summary: string;
    actionLabel: string | null;
    actionPath: string | null;
    priority: number;
    createdAt: Date;
}) {
    return {
        ...insight,
        createdAt: insight.createdAt.toISOString()
    };
}

export function serializeCoachMessage(message: {
    id: string;
    role: CoachMessageRole;
    content: string;
    usedLiveModel: boolean;
    model: string | null;
    createdAt: Date;
}) {
    return {
        id: message.id,
        role: message.role === CoachMessageRole.USER ? "user" : "assistant",
        content: message.content,
        usedLiveModel: message.usedLiveModel,
        model: message.model,
        createdAt: message.createdAt.toISOString()
    };
}
