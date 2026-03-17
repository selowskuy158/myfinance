export type ShowcaseMetric = {
    label: string;
    value: string;
    detail: string;
};

export type ShowcaseFeature = {
    title: string;
    description: string;
    accent: string;
};

export type ShowcaseCapture = {
    id: string;
    title: string;
    description: string;
    src: string;
    tone: "desktop" | "mobile";
};

export type ShowcaseDemoScene = {
    id: string;
    title: string;
    description: string;
    screenshot: string;
    cta: string;
    duration: number;
};

export const heroMetrics: ShowcaseMetric[] = [
    {
        label: "iPhone-first flow",
        value: "5",
        detail: "Login, dashboard, activity, planner, and AI coach captured from the native app."
    },
    {
        label: "Live coach layer",
        value: "1",
        detail: "A single mobile thread for purchases, drift, cash buffer, and next actions."
    },
    {
        label: "Native visual system",
        value: "100%",
        detail: "Every featured screenshot comes from the iPhone app experience only."
    }
];

export const featureCards: ShowcaseFeature[] = [
    {
        title: "Login and onboarding",
        description: "A dark, premium welcome screen that introduces the product and transitions into account entry.",
        accent: "text-emerald-300"
    },
    {
        title: "Dashboard intelligence",
        description: "See monthly position, spend concentration, upcoming commitments, and AI priorities at a glance.",
        accent: "text-cyan-300"
    },
    {
        title: "Activity tracking",
        description: "Track income and expense history in a mobile-native flow built for quick reviews and edits.",
        accent: "text-amber-200"
    },
    {
        title: "Planner",
        description: "Shape wages, fixed bills, due dates, and flexible categories before the month drifts.",
        accent: "text-fuchsia-200"
    },
    {
        title: "AI coaching",
        description: "Ask direct questions and get mobile coaching about buffer, affordability, and what to cut next.",
        accent: "text-violet-200"
    }
];

export const mobileCaptures: ShowcaseCapture[] = [
    {
        id: "mobile-login",
        title: "iPhone login",
        description: "Native welcome and entry flow before the user reaches the finance workspace.",
        src: "/showcase/mobile/login.png",
        tone: "mobile"
    },
    {
        id: "mobile-dashboard",
        title: "iPhone dashboard",
        description: "Monthly position, top metrics, and spend concentration in a fast mobile read.",
        src: "/showcase/mobile/dashboard.png",
        tone: "mobile"
    },
    {
        id: "mobile-transactions",
        title: "iPhone activity",
        description: "Review tracked activity and daily money movement on the go.",
        src: "/showcase/mobile/transactions.png",
        tone: "mobile"
    },
    {
        id: "mobile-planner",
        title: "iPhone planner",
        description: "Shape the month with income, bills, due dates, and flexible spending lanes.",
        src: "/showcase/mobile/planner.png",
        tone: "mobile"
    },
    {
        id: "mobile-coach",
        title: "iPhone AI coach",
        description: "Carry the CFO thread, quick prompts, and live coaching in your pocket.",
        src: "/showcase/mobile/coach.png",
        tone: "mobile"
    }
];

export const demoPrompt =
    "Using MyFinance through Codex and ChatGPT, show me where my month is drifting, whether I can afford a $600 weekend trip, and what I should change next.";

export const demoScenes: ShowcaseDemoScene[] = [
    {
        id: "scene-login",
        title: "Step 1: Enter the product through a premium mobile welcome",
        description: "The first screen frames MyFinance as a personal finance OS before the user moves into the working views.",
        screenshot: "/showcase/mobile/login.png",
        cta: "Open login screen",
        duration: 2800
    },
    {
        id: "scene-dashboard",
        title: "Step 2: Read the month instantly",
        description: "The dashboard surfaces monthly position, savings rate, and spend concentration before the user does manual math.",
        screenshot: "/showcase/mobile/dashboard.png",
        cta: "Open dashboard view",
        duration: 3200
    },
    {
        id: "scene-planner",
        title: "Step 3: Shape the month in the planner",
        description: "Income, bills, and due dates are adjusted in one mobile planning surface to keep the month controllable.",
        screenshot: "/showcase/mobile/planner.png",
        cta: "Inspect planner",
        duration: 3200
    },
    {
        id: "scene-coach",
        title: "Step 4: Ask the AI what to do next",
        description: "The coach turns the current month into concrete recommendations, affordability checks, and next actions.",
        screenshot: "/showcase/mobile/coach.png",
        cta: "View mobile coach",
        duration: 3600
    }
];

export const tickerItems = [
    "Login flow",
    "Cash flow",
    "Monthly position",
    "Activity feed",
    "Mortgage due",
    "Planner lanes",
    "AI coach",
    "Quick prompts",
    "Trip affordability"
];
