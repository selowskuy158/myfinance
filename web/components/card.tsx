import { ReactNode } from "react";

import { cn } from "@/lib/utils";

type CardProps = {
    children: ReactNode;
    className?: string;
};

export function Card({ children, className }: CardProps) {
    return (
        <div
            className={cn(
                "surface-card premium-hover rounded-[30px] p-6 sm:p-7",
                className
            )}
        >
            {children}
        </div>
    );
}
