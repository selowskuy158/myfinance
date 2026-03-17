"use client";

import Image from "next/image";
import Link from "next/link";
import { ArrowRight, BrainCircuit, Play, ShieldCheck, Sparkles, Wallet } from "lucide-react";
import { useEffect, useState } from "react";

import {
    demoPrompt,
    demoScenes,
    featureCards,
    heroMetrics,
    mobileCaptures
} from "@/components/showcase/showcase-data";

function useReducedMotion() {
    const [reducedMotion, setReducedMotion] = useState(false);

    useEffect(() => {
        const media = window.matchMedia("(prefers-reduced-motion: reduce)");

        const update = () => setReducedMotion(media.matches);

        update();
        media.addEventListener("change", update);

        return () => media.removeEventListener("change", update);
    }, []);

    return reducedMotion;
}

export function ShowcasePage() {
    const reducedMotion = useReducedMotion();
    const [sceneIndex, setSceneIndex] = useState(0);
    const [typedLength, setTypedLength] = useState(demoPrompt.length);

    useEffect(() => {
        if (reducedMotion) {
            setTypedLength(demoPrompt.length);
            return;
        }

        setTypedLength(0);
        const interval = window.setInterval(() => {
            setTypedLength((current) => {
                if (current >= demoPrompt.length) {
                    window.clearInterval(interval);
                    return current;
                }

                return current + 2;
            });
        }, 42);

        return () => window.clearInterval(interval);
    }, [reducedMotion]);

    useEffect(() => {
        if (reducedMotion) {
            return;
        }

        const timeout = window.setTimeout(() => {
            setSceneIndex((current) => (current + 1) % demoScenes.length);
        }, demoScenes[sceneIndex]?.duration ?? 3200);

        return () => window.clearTimeout(timeout);
    }, [reducedMotion, sceneIndex]);

    const currentScene = demoScenes[sceneIndex] ?? demoScenes[0];

    return (
        <div className="showcase-shell">
            <AnimatedBackground />

            <div className="relative z-10 mx-auto max-w-7xl px-5 pb-20 pt-6 sm:px-6 lg:px-8">
                <header className="showcase-nav">
                    <div className="flex items-center gap-4">
                        <div className="showcase-logo">
                            <Wallet className="size-5" />
                        </div>
                        <div>
                            <p className="text-lg font-semibold tracking-[-0.04em] text-white">MyFinance</p>
                            <p className="text-xs uppercase tracking-[0.24em] text-white/46">Showcase experience</p>
                        </div>
                    </div>

                    <div className="hidden items-center gap-3 lg:flex">
                        <a href="#features" className="showcase-nav-link">
                            Features
                        </a>
                        <a href="#gallery" className="showcase-nav-link">
                            Captures
                        </a>
                        <a href="#demo" className="showcase-nav-link">
                            AI walkthrough
                        </a>
                        <a href="#gallery" className="showcase-nav-cta">
                            See captures
                        </a>
                    </div>
                </header>

                <main className="space-y-8 pt-10 sm:pt-14">
                    <section className="grid gap-10 lg:grid-cols-[1.04fr_0.96fr] lg:items-center">
                        <div className="space-y-7">
                            <div className="inline-flex items-center gap-3 rounded-full border border-white/10 bg-white/6 px-4 py-2 text-sm font-medium text-white/84 backdrop-blur-xl">
                                <span className="size-2 rounded-full bg-emerald-300" />
                                Animated product website for the MyFinance system
                            </div>

                            <div className="max-w-3xl space-y-5">
                                <h1 className="showcase-display text-5xl font-semibold leading-[0.95] tracking-[-0.08em] text-white sm:text-6xl lg:text-[5.4rem]">
                                    The MyFinance iPhone app,
                                    <span className="block text-cyan-200">shown feature by feature.</span>
                                </h1>
                                <p className="max-w-2xl text-base leading-8 text-white/72 sm:text-lg">
                                    This version of the showcase focuses only on the native iPhone experience: login, dashboard, activity, planner, and AI coach.
                                    No browser dashboard, no mixed platform story, just the mobile product rendered through real screenshots and motion.
                                </p>
                            </div>

                            <div className="flex flex-wrap gap-3">
                                <a href="#gallery" className="showcase-primary-button">
                                    Browse the iPhone flow
                                    <ArrowRight className="size-4" />
                                </a>
                                <a href="#demo" className="showcase-secondary-button">
                                    <Play className="size-4" />
                                    Watch the AI flow
                                </a>
                            </div>

                            <div className="grid gap-3 sm:grid-cols-3">
                                {heroMetrics.map((item) => (
                                    <div key={item.label} className="showcase-glass-card p-5">
                                        <p className="text-xs uppercase tracking-[0.2em] text-white/42">{item.label}</p>
                                        <p className="mt-4 font-[var(--font-sora)] text-4xl font-semibold tracking-[-0.06em] text-white">
                                            {item.value}
                                        </p>
                                        <p className="mt-3 text-sm leading-6 text-white/62">{item.detail}</p>
                                    </div>
                                ))}
                            </div>
                        </div>

                        <div className="relative min-h-[38rem]">
                            <div className="showcase-phone-card absolute left-0 top-0">
                                <div className="showcase-phone-notch" />
                                <div className="relative h-full overflow-hidden rounded-[2.2rem]">
                                    <Image
                                        src="/showcase/mobile/login.png"
                                        alt="MyFinance iPhone login"
                                        fill
                                        className="object-cover object-top"
                                        priority
                                    />
                                </div>
                            </div>

                            <div className="showcase-phone-card absolute -bottom-3 right-0 sm:right-6 lg:-right-4">
                                <div className="showcase-phone-notch" />
                                <div className="relative h-full overflow-hidden rounded-[2.2rem]">
                                    <Image
                                        src="/showcase/mobile/dashboard.png"
                                        alt="MyFinance iPhone dashboard"
                                        fill
                                        className="object-cover object-top"
                                        priority
                                    />
                                </div>
                            </div>

                            <div className="showcase-floating-stat absolute bottom-4 left-0">
                                <Sparkles className="size-4 text-fuchsia-200" />
                                iPhone-first product story only
                            </div>
                        </div>
                    </section>

                    <section id="features" className="showcase-panel space-y-6">
                        <div className="flex flex-col gap-4 lg:flex-row lg:items-end lg:justify-between">
                            <div className="max-w-3xl">
                                <p className="showcase-section-label">What MyFinance does</p>
                                <h2 className="showcase-display mt-3 text-4xl font-semibold tracking-[-0.06em] text-white">
                                    Real money workflows, not generic fintech hero copy.
                                </h2>
                            </div>
                            <p className="max-w-xl text-sm leading-7 text-white/60">
                                The site summarizes the actual app surface that already exists in this repo and uses those screens as the visual source of truth.
                            </p>
                        </div>

                        <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-5">
                            {featureCards.map((item) => (
                                <div key={item.title} className="showcase-glass-card min-h-56 p-5">
                                    <p className={`text-sm font-semibold uppercase tracking-[0.18em] ${item.accent}`}>{item.title}</p>
                                    <p className="mt-5 text-sm leading-7 text-white/68">{item.description}</p>
                                </div>
                            ))}
                        </div>
                    </section>

                    <section id="gallery">
                        <div className="showcase-panel">
                            <div className="flex items-center justify-between gap-4">
                                <div>
                                    <p className="showcase-section-label">Every feature, captured</p>
                                    <h2 className="showcase-display mt-3 text-3xl font-semibold tracking-[-0.05em] text-white">
                                        iPhone product gallery
                                    </h2>
                                </div>
                                <span className="showcase-badge">
                                    <ShieldCheck className="size-4" />
                                    Native app screens
                                </span>
                            </div>

                            <div className="mt-6 grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
                                {mobileCaptures.map((item) => (
                                    <CaptureCard key={item.id} item={item} />
                                ))}
                            </div>
                        </div>
                    </section>

                    <section id="demo" className="showcase-panel grid gap-6 xl:grid-cols-[0.88fr_1.12fr]">
                        <div className="space-y-5">
                            <div>
                                <p className="showcase-section-label">AI walkthrough</p>
                                <h2 className="showcase-display mt-3 text-4xl font-semibold tracking-[-0.06em] text-white">
                                    A code-driven demo that feels like a product video.
                                </h2>
                                <p className="mt-4 max-w-xl text-sm leading-7 text-white/66">
                                    Instead of shipping a separate MP4, the page stages a prompt, rotates through real screens, and explains how MyFinance responds.
                                </p>
                            </div>

                            <div className="showcase-demo-console">
                                <div className="flex items-center justify-between gap-3 border-b border-white/8 pb-4">
                                    <div>
                                        <p className="text-sm font-semibold uppercase tracking-[0.18em] text-cyan-200">Codex / ChatGPT prompt</p>
                                        <p className="mt-2 text-xs uppercase tracking-[0.16em] text-white/38">Simulated product walkthrough</p>
                                    </div>
                                    <BrainCircuit className="size-5 text-emerald-200" />
                                </div>

                                <div className="mt-5 rounded-[24px] border border-white/8 bg-black/26 p-4">
                                    <p className="text-sm leading-7 text-white/84">
                                        {demoPrompt.slice(0, typedLength)}
                                        {typedLength < demoPrompt.length ? <span className="showcase-cursor">|</span> : null}
                                    </p>
                                </div>

                                <div className="mt-5 grid gap-3">
                                    {demoScenes.map((scene, index) => (
                                        <button
                                            key={scene.id}
                                            type="button"
                                            onClick={() => setSceneIndex(index)}
                                            className={`showcase-scene-row ${sceneIndex === index ? "is-active" : ""}`}
                                        >
                                            <span className="text-left">
                                                <span className="block text-sm font-semibold text-white">{scene.title}</span>
                                                <span className="mt-1 block text-sm leading-6 text-white/56">{scene.description}</span>
                                            </span>
                                            <ArrowRight className="size-4 shrink-0 text-white/50" />
                                        </button>
                                    ))}
                                </div>
                            </div>
                        </div>

                        <div className="space-y-4">
                            <div className="showcase-demo-stage">
                                <div className="flex items-start justify-between gap-3">
                                    <div>
                                        <p className="text-sm font-semibold uppercase tracking-[0.18em] text-emerald-200">Current scene</p>
                                        <h3 className="showcase-display mt-2 text-3xl font-semibold tracking-[-0.05em] text-white">
                                            {currentScene.title}
                                        </h3>
                                    </div>
                                    <span className="showcase-badge">
                                        <Play className="size-4" />
                                        Autoplay
                                    </span>
                                </div>

                                    <div key={currentScene.id} className="ai-reveal mt-5">
                                    <div className="relative overflow-hidden rounded-[30px] border border-white/10 bg-[#09121e] aspect-[0.72/1]">
                                        <Image
                                            src={currentScene.screenshot}
                                            alt={currentScene.title}
                                            fill
                                            loading="eager"
                                            className="object-cover object-top"
                                        />
                                    </div>
                                </div>

                                <div className="mt-5 flex flex-wrap items-center justify-between gap-3">
                                    <p className="max-w-xl text-sm leading-7 text-white/68">{currentScene.description}</p>
                                    <button type="button" className="showcase-primary-button">
                                        {currentScene.cta}
                                    </button>
                                </div>
                            </div>

                            <div className="showcase-glass-card p-5">
                                <p className="text-xs font-semibold uppercase tracking-[0.18em] text-white/40">Flow summary</p>
                                <p className="mt-3 text-sm leading-7 text-white/64">
                                    The walkthrough now stays minimal: one prompt, one current screen, and a clean explanation of what the user is seeing.
                                </p>
                            </div>
                        </div>
                    </section>

                    <section className="showcase-cta-panel">
                        <div className="grid gap-6 lg:grid-cols-[1.08fr_0.92fr] lg:items-center">
                            <div>
                                <p className="showcase-section-label">Launch the product story</p>
                                <h2 className="showcase-display mt-3 max-w-4xl text-4xl font-semibold tracking-[-0.06em] text-white sm:text-5xl">
                                    Login, dashboard, activity, planner, and AI coach. One iPhone flow.
                                </h2>
                            </div>

                            <div className="space-y-5">
                                <p className="text-sm leading-7 text-white/68">
                                    The showcase route now acts as a mobile product presentation page for the native app only, with every featured panel sourced from iPhone captures.
                                </p>
                                <div className="flex flex-wrap gap-3">
                                    <Link href="/showcase" className="showcase-secondary-button">
                                        Refresh this page
                                    </Link>
                                    <a href="#gallery" className="showcase-primary-button">
                                        Revisit the captures
                                        <ArrowRight className="size-4" />
                                    </a>
                                </div>
                            </div>
                        </div>
                    </section>
                </main>
            </div>
        </div>
    );
}

function AnimatedBackground() {
    return (
        <div aria-hidden className="pointer-events-none absolute inset-0 overflow-hidden">
            <div className="showcase-grid" />
            <div className="showcase-orb showcase-orb-a" />
            <div className="showcase-orb showcase-orb-b" />
            <div className="showcase-orb showcase-orb-c" />
        </div>
    );
}

function CaptureCard({
    item
}: {
    item: {
        id: string;
        title: string;
        description: string;
        src: string;
        tone: "desktop" | "mobile";
    };
}) {
    return (
        <article className="showcase-capture-card">
            <div className="relative overflow-hidden rounded-[26px] border border-white/10 bg-[#0b1524] aspect-[0.74/1]">
                <Image src={item.src} alt={item.title} fill className="object-cover object-top" />
            </div>
            <div className="mt-4">
                <h3 className="text-xl font-semibold tracking-[-0.03em] text-white">{item.title}</h3>
                <p className="mt-2 text-sm leading-7 text-white/62">{item.description}</p>
            </div>
        </article>
    );
}
