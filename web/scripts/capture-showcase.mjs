import { spawn } from "node:child_process";
import { mkdir, copyFile } from "node:fs/promises";
import path from "node:path";
import process from "node:process";
import { chromium } from "playwright";

const ROOT = process.cwd();
const PUBLIC_DIR = path.join(ROOT, "public", "showcase");
const MOBILE_CAPTURE_DIR = path.join(PUBLIC_DIR, "mobile");
const TMP_SCREENSHOT_DIR = path.join(ROOT, "..", "tmp", "screenshots");
const PORT = Number(process.env.SHOWCASE_PORT ?? 3005);
const BASE_URL = `http://127.0.0.1:${PORT}`;

const mobileSources = [
    { from: "login.png", to: "login.png" },
    { from: "dashboard.png", to: "dashboard.png" },
    { from: "transactions.png", to: "transactions.png" },
    { from: "planner.png", to: "planner.png" },
    { from: "coach.png", to: "coach.png" }
];

async function waitForServer() {
    const startedAt = Date.now();

    while (Date.now() - startedAt < 120000) {
        try {
            const response = await fetch(`${BASE_URL}/showcase`, { redirect: "manual" });

            if (response.ok || response.status === 307 || response.status === 308) {
                return;
            }
        } catch {}

        await new Promise((resolve) => setTimeout(resolve, 1000));
    }

    throw new Error("Timed out waiting for the Next.js dev server.");
}

async function syncMobileScreenshots() {
    await mkdir(MOBILE_CAPTURE_DIR, { recursive: true });

    for (const item of mobileSources) {
        await copyFile(path.join(TMP_SCREENSHOT_DIR, item.from), path.join(MOBILE_CAPTURE_DIR, item.to));
    }
}

async function captureShowcaseScreenshots(browser) {
    const desktopPage = await browser.newPage({
        viewport: { width: 1600, height: 620 },
        deviceScaleFactor: 1.5
    });

    await desktopPage.goto(`${BASE_URL}/showcase`, { waitUntil: "networkidle" });
    await desktopPage.screenshot({
        path: path.join(PUBLIC_DIR, "showcase-full.png"),
        fullPage: true
    });
    await desktopPage.close();

    const mobileContext = await browser.newContext({
        viewport: { width: 430, height: 932 },
        userAgent:
            "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
    });
    const mobilePage = await mobileContext.newPage();
    await mobilePage.goto(`${BASE_URL}/showcase`, { waitUntil: "networkidle" });
    await mobilePage.screenshot({
        path: path.join(PUBLIC_DIR, "showcase-mobile.png"),
        fullPage: true
    });
    await mobileContext.close();
}

async function main() {
    await syncMobileScreenshots();

    const server = spawn("npm", ["run", "dev", "--", "--hostname", "127.0.0.1", "--port", String(PORT)], {
        cwd: ROOT,
        env: {
            ...process.env,
            OPENAI_API_KEY: ""
        },
        stdio: "inherit"
    });

    try {
        await waitForServer();

        const browser = await chromium.launch({ headless: true });
        await captureShowcaseScreenshots(browser);
        await browser.close();
    } finally {
        server.kill("SIGTERM");
    }
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
