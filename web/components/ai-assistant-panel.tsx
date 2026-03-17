"use client";

import { useEffect, useMemo, useRef, useState, useTransition } from "react";

type AiAssistantPanelProps = {
    hasLiveAI: boolean;
    initialMessages: ChatMessage[];
};

type ChatMessage = {
    id: string;
    role: "user" | "assistant";
    content: string;
    usedLiveModel?: boolean;
    model?: string | null;
    createdAt: string;
};

type StreamEvent =
    | {
          type: "meta";
          usingRealAI: boolean;
          persisted: boolean;
          model: string | null;
          userMessage: ChatMessage | null;
      }
    | {
          type: "delta";
          delta: string;
      }
    | {
          type: "done";
          reply: string;
          usingRealAI: boolean;
          persisted: boolean;
          model: string | null;
          assistantMessage: ChatMessage | null;
      }
    | {
          type: "error";
          error: string;
      };

type AffordabilityResult = {
    decision: "yes" | "not_yet" | "risky";
    explanation: string;
    safeAlternative: string | null;
    tradeoffs: string[];
};

export function AIAssistantPanel({ hasLiveAI, initialMessages }: AiAssistantPanelProps) {
    const [pendingAffordability, startAffordability] = useTransition();
    const [question, setQuestion] = useState("");
    const [messages, setMessages] = useState<ChatMessage[]>(initialMessages);
    const [chatPending, setChatPending] = useState(false);
    const [chatError, setChatError] = useState<string | null>(null);
    const [persistenceNote, setPersistenceNote] = useState<string | null>(
        initialMessages.length > 0 ? "Recent AI coaching history is loaded from your saved workspace." : null
    );

    const [itemName, setItemName] = useState("");
    const [itemCost, setItemCost] = useState("");
    const [paymentType, setPaymentType] = useState<"one_time" | "monthly">("one_time");
    const [affordabilityResult, setAffordabilityResult] = useState<AffordabilityResult | null>(null);
    const [affordabilityError, setAffordabilityError] = useState<string | null>(null);
    const transcriptRef = useRef<HTMLDivElement>(null);

    const hasMessages = messages.length > 0;
    const assistantExamples = useMemo(
        () => [
            "Can I spend $600 on a weekend trip this month?",
            "Should I increase savings or pay debt faster?",
            "What is the safest way to fix my grocery overspend?"
        ],
        []
    );

    useEffect(() => {
        const transcript = transcriptRef.current;

        if (!transcript) {
            return;
        }

        transcript.scrollTop = transcript.scrollHeight;
    }, [messages, chatPending]);

    async function submitQuestion(event: React.FormEvent<HTMLFormElement>) {
        event.preventDefault();

        const trimmedQuestion = question.trim();

        if (trimmedQuestion.length < 4 || chatPending) {
            return;
        }

        const timestamp = new Date().toISOString();
        const optimisticUserId = `optimistic-user-${Date.now()}`;
        const optimisticAssistantId = `optimistic-assistant-${Date.now()}`;

        setChatError(null);
        setPersistenceNote(null);
        setQuestion("");
        setChatPending(true);
        setMessages((current) => [
            ...current,
            {
                id: optimisticUserId,
                role: "user",
                content: trimmedQuestion,
                createdAt: timestamp
            },
            {
                id: optimisticAssistantId,
                role: "assistant",
                content: "",
                createdAt: timestamp
            }
        ]);

        try {
            const response = await fetch("/api/ai-chat", {
                method: "POST",
                headers: {
                    "Content-Type": "application/json"
                },
                body: JSON.stringify({ message: trimmedQuestion })
            });

            if (!response.ok || !response.body) {
                const data = (await response.json()) as { error?: string };
                setChatError(data.error ?? "Unable to get AI guidance.");
                setMessages((current) => current.filter((message) => message.id !== optimisticAssistantId));
                setChatPending(false);
                return;
            }

            const reader = response.body.getReader();
            const decoder = new TextDecoder();
            let buffer = "";

            while (true) {
                const { done, value } = await reader.read();
                buffer += decoder.decode(value, { stream: !done });

                const events = buffer.split("\n\n");
                buffer = events.pop() ?? "";

                for (const rawEvent of events) {
                    const event = parseStreamEvent(rawEvent);

                    if (!event) {
                        continue;
                    }

                    if (event.type === "meta") {
                        if (event.userMessage) {
                            const savedUserMessage = event.userMessage;
                            setMessages((current) =>
                                current.map((message) =>
                                    message.id === optimisticUserId ? savedUserMessage : message
                                )
                            );
                        }

                        setPersistenceNote(
                            event.persisted
                                ? "This conversation is being saved to your AI coach history."
                                : "Live response only. Sign in with a migrated database to save coach history."
                        );
                    }

                    if (event.type === "delta") {
                        setMessages((current) =>
                            current.map((message) =>
                                message.id === optimisticAssistantId
                                    ? { ...message, content: `${message.content}${event.delta}` }
                                    : message
                            )
                        );
                    }

                    if (event.type === "done") {
                        const savedAssistantMessage = event.assistantMessage;
                        setMessages((current) =>
                            current.map((message) => {
                                if (message.id !== optimisticAssistantId) {
                                    return message;
                                }

                                return (
                                    savedAssistantMessage ?? {
                                        ...message,
                                        content: event.reply,
                                        usedLiveModel: event.usingRealAI,
                                        model: event.model
                                    }
                                );
                            })
                        );
                        setPersistenceNote(
                            event.persisted
                                ? "Saved to your AI coach history."
                                : "Response completed, but it was not saved to persistent history."
                        );
                    }

                    if (event.type === "error") {
                        setChatError(event.error);
                        setMessages((current) => current.filter((message) => message.id !== optimisticAssistantId));
                    }
                }

                if (done) {
                    break;
                }
            }
        } catch {
            setChatError("Unable to get AI guidance right now.");
            setMessages((current) => current.filter((message) => message.id !== optimisticAssistantId));
        } finally {
            setChatPending(false);
        }
    }

    function submitAffordability(event: React.FormEvent<HTMLFormElement>) {
        event.preventDefault();
        setAffordabilityError(null);

        startAffordability(async () => {
            const response = await fetch("/api/ai-affordability", {
                method: "POST",
                headers: {
                    "Content-Type": "application/json"
                },
                body: JSON.stringify({
                    itemName,
                    itemCost: Number(itemCost),
                    paymentType
                })
            });

            const data = (await response.json()) as AffordabilityResult & { error?: string };

            if (!response.ok) {
                setAffordabilityError(data.error ?? "Unable to analyze affordability.");
                return;
            }

            setAffordabilityResult(data);
        });
    }

    return (
        <div className="grid gap-6 xl:grid-cols-[1.25fr_0.75fr]">
            <section className="panel-dark rounded-[32px] p-6 shadow-[0_24px_80px_-36px_rgba(0,0,0,0.9)] sm:p-8">
                <div className="flex flex-wrap items-start justify-between gap-4">
                    <div className="max-w-2xl">
                        <p className="text-sm font-medium text-emerald-300">Live AI connection</p>
                        <h2 className="mt-1 text-3xl font-semibold tracking-tight">Talk to MyFinance AI</h2>
                        <p className="text-on-dark-muted mt-3 text-sm leading-7">
                            This now streams live, keeps a running coach transcript, and saves signed-in conversations so users can
                            come back to past advice instead of starting from zero.
                        </p>
                    </div>
                    <span
                        className={`rounded-full px-3 py-1 text-xs font-semibold ${
                            hasLiveAI ? "bg-emerald-400/20 text-emerald-200" : "bg-amber-400/20 text-amber-100"
                        }`}
                    >
                        {hasLiveAI ? "OpenAI live" : "Fallback mode"}
                    </span>
                </div>

                <form onSubmit={submitQuestion} className="mt-6 space-y-4">
                    <textarea
                        value={question}
                        onChange={(event) => setQuestion(event.target.value)}
                        placeholder="Ask a concrete finance question..."
                        className="text-on-dark-strong min-h-32 w-full rounded-[28px] border border-white/12 bg-white/8 px-5 py-4 text-sm outline-none transition placeholder:text-white/55 focus:border-emerald-400"
                    />
                    <div className="flex flex-wrap items-center justify-between gap-3">
                        <div className="flex flex-wrap gap-2">
                            {assistantExamples.map((example) => (
                                <button
                                    key={example}
                                    type="button"
                                    onClick={() => setQuestion(example)}
                                    className="glass-pill rounded-full px-3 py-2 text-xs font-medium text-white/88"
                                >
                                    {example}
                                </button>
                            ))}
                        </div>
                        <button
                            type="submit"
                            disabled={chatPending || question.trim().length < 4}
                            className="btn-accent rounded-full px-5 py-3 text-sm font-semibold transition disabled:opacity-50"
                        >
                            {chatPending ? "Streaming..." : "Ask AI"}
                        </button>
                    </div>
                </form>

                {chatError ? <p className="mt-4 text-sm font-medium text-rose-300">{chatError}</p> : null}
                {persistenceNote ? <p className="mt-3 text-sm font-medium text-emerald-200">{persistenceNote}</p> : null}

                <div
                    ref={transcriptRef}
                    className="mt-6 flex min-h-80 max-h-[34rem] flex-col gap-4 overflow-y-auto rounded-[28px] border border-white/10 bg-black/30 px-5 py-5"
                >
                    {!hasMessages && !chatPending ? (
                        <p className="text-on-dark-soft text-sm leading-7">
                            Ask a direct question and the assistant will stream an answer into this transcript. Signed-in users will
                            also see the conversation saved here on refresh.
                        </p>
                    ) : null}

                    {messages.map((message) => (
                        <div
                            key={message.id}
                            className={`max-w-[90%] rounded-[24px] px-4 py-4 ${
                                message.role === "user"
                                    ? "ml-auto bg-emerald-400/18 text-white"
                                    : "bg-white/8 text-white"
                            }`}
                        >
                            <div className="flex items-center justify-between gap-3">
                                <span className="text-xs font-semibold uppercase tracking-[0.16em] text-white/72">
                                    {message.role === "user" ? "You" : message.usedLiveModel ? "AI live" : "AI coach"}
                                </span>
                                {message.model ? (
                                    <span className="text-[11px] font-medium text-white/55">{message.model}</span>
                                ) : null}
                            </div>
                            <p className="mt-3 whitespace-pre-wrap text-sm leading-7 text-white/92">
                                {message.content || (chatPending && message.role === "assistant" ? "Thinking..." : "")}
                            </p>
                        </div>
                    ))}
                </div>
            </section>

            <section className="space-y-6">
                <div className="rounded-[32px] border border-slate-200 bg-white/90 p-6 shadow-[0_24px_80px_-36px_rgba(0,0,0,0.16)]">
                    <p className="text-sm font-medium text-slate-500">Real-time user input</p>
                    <h3 className="mt-1 text-2xl font-semibold tracking-tight text-slate-950">Can I afford this?</h3>
                    <p className="mt-2 text-sm leading-6 text-slate-600">
                        Run a purchase decision against your current finances and get a simple yes, not yet, or risky answer with
                        tradeoffs.
                    </p>

                    <form onSubmit={submitAffordability} className="mt-5 grid gap-3">
                        <input
                            value={itemName}
                            onChange={(event) => setItemName(event.target.value)}
                            placeholder="Weekend trip, new laptop, gym membership..."
                            className="w-full rounded-3xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                        />
                        <div className="grid gap-3 sm:grid-cols-2">
                            <input
                                value={itemCost}
                                onChange={(event) => setItemCost(event.target.value.replace(/[^\d.]/g, ""))}
                                placeholder="0.00"
                                inputMode="decimal"
                                className="w-full rounded-3xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                            />
                            <select
                                value={paymentType}
                                onChange={(event) => setPaymentType(event.target.value as "one_time" | "monthly")}
                                className="w-full rounded-3xl border border-slate-200 bg-white px-4 py-3 text-sm outline-none transition focus:border-emerald-500"
                            >
                                <option value="one_time">One-time cost</option>
                                <option value="monthly">Monthly cost</option>
                            </select>
                        </div>
                        <div className="flex justify-end">
                            <button
                                type="submit"
                                disabled={pendingAffordability || itemName.trim().length < 2 || Number(itemCost) <= 0}
                                className="rounded-full bg-slate-950 px-5 py-3 text-sm font-semibold text-white transition hover:bg-slate-800 disabled:opacity-50"
                            >
                                {pendingAffordability ? "Analyzing..." : "Run analysis"}
                            </button>
                        </div>
                    </form>

                    {affordabilityError ? <p className="mt-3 text-sm font-medium text-rose-600">{affordabilityError}</p> : null}

                    {affordabilityResult ? (
                        <div className="mt-4 rounded-3xl bg-slate-50 px-5 py-5">
                            <div className="flex items-center justify-between">
                                <p className="text-sm font-medium text-slate-500">Decision</p>
                                <span
                                    className={`rounded-full px-3 py-1 text-xs font-semibold uppercase ${
                                        affordabilityResult.decision === "yes"
                                            ? "bg-emerald-100 text-emerald-700"
                                            : affordabilityResult.decision === "not_yet"
                                              ? "bg-amber-100 text-amber-700"
                                              : "bg-rose-100 text-rose-700"
                                    }`}
                                >
                                    {affordabilityResult.decision.replace("_", " ")}
                                </span>
                            </div>
                            <p className="mt-3 text-sm leading-6 text-slate-700">{affordabilityResult.explanation}</p>
                            {affordabilityResult.safeAlternative ? (
                                <p className="mt-3 text-sm font-medium text-slate-950">
                                    Better option: {affordabilityResult.safeAlternative}
                                </p>
                            ) : null}
                            <ul className="mt-3 space-y-2 text-sm leading-6 text-slate-600">
                                {affordabilityResult.tradeoffs.map((tradeoff) => (
                                    <li key={tradeoff}>{tradeoff}</li>
                                ))}
                            </ul>
                        </div>
                    ) : null}
                </div>
            </section>
        </div>
    );
}

function parseStreamEvent(rawEvent: string): StreamEvent | null {
    const lines = rawEvent
        .split("\n")
        .filter((line) => line.startsWith("data:"))
        .map((line) => line.replace(/^data:\s*/, ""))
        .join("");

    if (!lines) {
        return null;
    }

    try {
        return JSON.parse(lines) as StreamEvent;
    } catch {
        return null;
    }
}
