import OpenAI from "openai";
import { zodTextFormat } from "openai/helpers/zod";

import { AIStrategyResponse, aiStrategyResponseSchema, AffordabilityResponse, affordThisSchema } from "@/lib/ai/types";

export type LLMMessageBundle = {
    system: string;
    user: string;
};

export type AIProvider = {
    generateStrategy(bundle: LLMMessageBundle): Promise<AIStrategyResponse | null>;
    generateAffordability(bundle: LLMMessageBundle): Promise<AffordabilityResponse | null>;
    generateChatReply(bundle: LLMMessageBundle): Promise<string | null>;
    streamChatReply(bundle: LLMMessageBundle): Promise<AsyncIterable<string> | null>;
    getModelName(): string | null;
};

class NullAIProvider implements AIProvider {
    async generateStrategy(_: LLMMessageBundle) {
        return null;
    }

    async generateAffordability(_: LLMMessageBundle) {
        return null;
    }

    async generateChatReply(_: LLMMessageBundle) {
        return null;
    }

    async streamChatReply(_: LLMMessageBundle) {
        return null;
    }

    getModelName() {
        return null;
    }
}

class OpenAIProvider implements AIProvider {
    constructor(
        private readonly client: OpenAI,
        private readonly model: string
    ) {}

    async generateStrategy(bundle: LLMMessageBundle) {
        try {
            const response = await this.client.responses.parse({
                model: this.model,
                instructions: bundle.system,
                input: bundle.user,
                text: {
                    format: zodTextFormat(aiStrategyResponseSchema, "finance_strategy")
                }
            });

            return response.output_parsed ?? null;
        } catch {
            return null;
        }
    }

    async generateAffordability(bundle: LLMMessageBundle) {
        try {
            const response = await this.client.responses.parse({
                model: this.model,
                instructions: bundle.system,
                input: bundle.user,
                text: {
                    format: zodTextFormat(affordThisSchema, "affordability_analysis")
                }
            });

            return response.output_parsed ?? null;
        } catch {
            return null;
        }
    }

    async generateChatReply(bundle: LLMMessageBundle) {
        try {
            const response = await this.client.responses.create({
                model: this.model,
                instructions: bundle.system,
                input: bundle.user
            });

            return response.output_text || null;
        } catch {
            return null;
        }
    }

    async streamChatReply(bundle: LLMMessageBundle) {
        try {
            const stream = await this.client.responses.create({
                model: this.model,
                instructions: bundle.system,
                input: bundle.user,
                stream: true
            });

            return (async function* () {
                for await (const event of stream) {
                    if (event.type === "response.output_text.delta") {
                        yield event.delta;
                    }
                }
            })();
        } catch {
            return null;
        }
    }

    getModelName() {
        return this.model;
    }
}

export function getAIProvider(): AIProvider {
    const apiKey = process.env.OPENAI_API_KEY;

    if (!apiKey) {
        return new NullAIProvider();
    }

    return new OpenAIProvider(
        new OpenAI({
            apiKey
        }),
        process.env.OPENAI_MODEL || "gpt-4.1-mini"
    );
}

export function hasLiveAIProvider() {
    return Boolean(process.env.OPENAI_API_KEY);
}

export function validateStrategyPayload(payload: unknown) {
    return aiStrategyResponseSchema.safeParse(payload);
}

export function validateAffordabilityPayload(payload: unknown) {
    return affordThisSchema.safeParse(payload);
}
