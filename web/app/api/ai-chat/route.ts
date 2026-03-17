import { CoachMessageRole } from "@prisma/client";
import { NextResponse } from "next/server";
import { z } from "zod";

import { handleApiError, parseJsonBody, serializeCoachMessage } from "@/lib/api";
import { getAuthenticatedUser } from "@/lib/auth";
import { startFinanceQuestionStream } from "@/lib/ai/engine";
import { prisma } from "@/lib/prisma";

export const runtime = "nodejs";

const schema = z.object({
    message: z.string().trim().min(4).max(1200)
});

function streamEvent(payload: unknown) {
    return `data: ${JSON.stringify(payload)}\n\n`;
}

export async function GET() {
    try {
        const sessionUser = await getAuthenticatedUser();

        if (!sessionUser) {
            return NextResponse.json([]);
        }

        const messages = await prisma.coachMessage.findMany({
            where: {
                userId: sessionUser.id
            },
            orderBy: {
                createdAt: "asc"
            },
            take: 20
        });

        return NextResponse.json(messages.map(serializeCoachMessage));
    } catch (error) {
        return handleApiError(error, "Unable to load AI coach history right now.");
    }
}

export async function POST(request: Request) {
    try {
        const parsed = await parseJsonBody(request, schema, "Please enter a clearer finance question.");
        const sessionUser = await getAuthenticatedUser();
        const { stream, usingRealAI, model } = await startFinanceQuestionStream(parsed.message);
        const encoder = new TextEncoder();
        let savedUserMessage:
            | {
                  id: string;
                  role: CoachMessageRole;
                  content: string;
                  usedLiveModel: boolean;
                  model: string | null;
                  createdAt: Date;
              }
            | null = null;

        if (sessionUser) {
            try {
                savedUserMessage = await prisma.coachMessage.create({
                    data: {
                        userId: sessionUser.id,
                        role: CoachMessageRole.USER,
                        content: parsed.message,
                        usedLiveModel: false,
                        model: null
                    }
                });
            } catch {
                savedUserMessage = null;
            }
        }

        return new Response(
            new ReadableStream({
                async start(controller) {
                    let reply = "";

                    controller.enqueue(
                        encoder.encode(
                            streamEvent({
                                type: "meta",
                                usingRealAI,
                                persisted: Boolean(savedUserMessage),
                                model,
                                userMessage: savedUserMessage ? serializeCoachMessage(savedUserMessage) : null
                            })
                        )
                    );

                    try {
                        for await (const chunk of stream) {
                            reply += chunk;
                            controller.enqueue(encoder.encode(streamEvent({ type: "delta", delta: chunk })));
                        }

                        let savedAssistantMessage:
                            | {
                                  id: string;
                                  role: CoachMessageRole;
                                  content: string;
                                  usedLiveModel: boolean;
                                  model: string | null;
                                  createdAt: Date;
                              }
                            | null = null;

                        if (sessionUser && reply.trim()) {
                            try {
                                savedAssistantMessage = await prisma.coachMessage.create({
                                    data: {
                                        userId: sessionUser.id,
                                        role: CoachMessageRole.ASSISTANT,
                                        content: reply.trim(),
                                        usedLiveModel: usingRealAI,
                                        model
                                    }
                                });
                            } catch {
                                savedAssistantMessage = null;
                            }
                        }

                        controller.enqueue(
                            encoder.encode(
                                streamEvent({
                                    type: "done",
                                    reply: reply.trim(),
                                    usingRealAI,
                                    persisted: Boolean(savedUserMessage && savedAssistantMessage),
                                    model,
                                    assistantMessage: savedAssistantMessage ? serializeCoachMessage(savedAssistantMessage) : null
                                })
                            )
                        );
                    } catch {
                        controller.enqueue(
                            encoder.encode(
                                streamEvent({
                                    type: "error",
                                    error: "The AI response was interrupted before it finished."
                                })
                            )
                        );
                    } finally {
                        controller.close();
                    }
                }
            }),
            {
                headers: {
                    "Content-Type": "text/event-stream; charset=utf-8",
                    "Cache-Control": "no-cache, no-transform",
                    Connection: "keep-alive"
                }
            }
        );
    } catch (error) {
        return handleApiError(error, "Unable to generate AI advice right now. Check your AI configuration and try again.");
    }
}
