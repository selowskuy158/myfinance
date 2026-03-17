import { ReactNode } from "react";

type PageHeaderProps = {
    eyebrow: string;
    title: string;
    description: string;
    action?: ReactNode;
};

export function PageHeader({ eyebrow, title, description, action }: PageHeaderProps) {
    return (
        <div className="panel-dark mb-6 overflow-hidden rounded-[34px] border border-white/8 px-6 py-7 shadow-[0_24px_80px_-36px_rgba(0,0,0,0.9)] sm:px-8 sm:py-8">
            <div className="flex flex-col gap-4 md:flex-row md:items-end md:justify-between">
                <div className="max-w-2xl">
                    <p className="text-sm font-semibold uppercase tracking-[0.28em] text-emerald-300">{eyebrow}</p>
                    <h1 className="mt-3 max-w-4xl font-[var(--font-sora)] text-4xl font-semibold tracking-[-0.05em] sm:text-5xl">
                        {title}
                    </h1>
                    <p className="text-on-dark-muted mt-4 max-w-2xl text-sm leading-7 sm:text-base">{description}</p>
                </div>
                {action}
            </div>
        </div>
    );
}
