export function getMonthKey(value: Date | string) {
    const date = typeof value === "string" ? new Date(value) : value;
    return `${date.getUTCFullYear()}-${String(date.getUTCMonth() + 1).padStart(2, "0")}`;
}

export function getCurrentMonthKey(referenceDate = new Date()) {
    return getMonthKey(referenceDate);
}

export function parseCalendarDate(value: string) {
    const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value);

    if (!match) {
        return null;
    }

    const year = Number(match[1]);
    const month = Number(match[2]);
    const day = Number(match[3]);

    if (!Number.isInteger(year) || month < 1 || month > 12 || day < 1 || day > 31) {
        return null;
    }

    const parsed = new Date(Date.UTC(year, month - 1, day, 12));

    if (
        Number.isNaN(parsed.getTime()) ||
        parsed.getUTCFullYear() !== year ||
        parsed.getUTCMonth() !== month - 1 ||
        parsed.getUTCDate() !== day
    ) {
        return null;
    }

    return parsed;
}

export function parseMonthInput(value: string) {
    const match = /^(\d{4})-(\d{2})$/.exec(value);

    if (!match) {
        return null;
    }

    const year = Number(match[1]);
    const month = Number(match[2]);

    if (!Number.isInteger(year) || month < 1 || month > 12) {
        return null;
    }

    const parsed = new Date(Date.UTC(year, month - 1, 1, 12));

    if (
        Number.isNaN(parsed.getTime()) ||
        parsed.getUTCFullYear() !== year ||
        parsed.getUTCMonth() !== month - 1
    ) {
        return null;
    }

    return parsed;
}
