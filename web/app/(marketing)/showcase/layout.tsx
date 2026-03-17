import type { Metadata } from "next";
import { Fraunces, Plus_Jakarta_Sans } from "next/font/google";
import { ReactNode } from "react";

const showcaseDisplay = Fraunces({
    subsets: ["latin"],
    variable: "--font-showcase-display"
});

const showcaseBody = Plus_Jakarta_Sans({
    subsets: ["latin"],
    variable: "--font-showcase-body"
});

export const metadata: Metadata = {
    title: "MyFinance Showcase",
    description: "Animated product website for the MyFinance app across desktop and iPhone experiences."
};

export default function ShowcaseLayout({ children }: Readonly<{ children: ReactNode }>) {
    return <div className={`${showcaseDisplay.variable} ${showcaseBody.variable}`}>{children}</div>;
}
