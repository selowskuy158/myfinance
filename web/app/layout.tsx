import type { Metadata } from "next";
import { Manrope, Sora } from "next/font/google";
import { ReactNode } from "react";

import "./globals.css";

const manrope = Manrope({
    subsets: ["latin"],
    variable: "--font-manrope"
});

const sora = Sora({
    subsets: ["latin"],
    variable: "--font-sora"
});

export const metadata: Metadata = {
    title: "MyFinance",
    description: "AI-powered personal finance app MVP"
};

export default async function RootLayout({ children }: Readonly<{ children: ReactNode }>) {
    return (
        <html lang="en" className={`${manrope.variable} ${sora.variable}`}>
            <body className="font-[var(--font-manrope)] antialiased">{children}</body>
        </html>
    );
}
