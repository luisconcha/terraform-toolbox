import { LOCALE, TIMEZONE } from "./config.js";

// --------------------------------------
// Formatação numérica
// --------------------------------------

export function toNumericValue(value) {
    if (
        value === null ||
        value === undefined ||
        (typeof value !== "number" &&
            (typeof value !== "string" || value.trim() === ""))
    ) {
        return null;
    }

    const numericValue = Number(value);

    return Number.isFinite(numericValue)
        ? numericValue
        : null;
}

export function formatValue(value, indicator) {
    const numericValue = toNumericValue(value);

    if (numericValue === null) {
        return "—";
    }

    const formatted = new Intl.NumberFormat(LOCALE, {
        minimumFractionDigits: indicator.decimals,
        maximumFractionDigits: indicator.decimals,
    }).format(numericValue);

    return indicator.key === "usd"
        ? `R$ ${formatted}`
        : `${formatted}%`;
}

// --------------------------------------
// Validação e formatação de datas
// --------------------------------------

export function isValidIsoDate(value) {
    if (
        typeof value !== "string" ||
        !/^\d{4}-\d{2}-\d{2}$/.test(value)
    ) {
        return false;
    }

    const date = new Date(`${value}T00:00:00Z`);

    return (
        !Number.isNaN(date.getTime()) &&
        date.toISOString().slice(0, 10) === value
    );
}

export function formatReferenceDate(value, frequency) {
    if (!isValidIsoDate(value)) {
        return "—";
    }

    const options = frequency === "monthly"
        ? { month: "long", year: "numeric" }
        : { day: "2-digit", month: "2-digit", year: "numeric" };

    return new Intl.DateTimeFormat(LOCALE, {
        ...options,
        timeZone: "UTC",
    }).format(new Date(`${value}T00:00:00Z`));
}

// --------------------------------------
// Manipulação de datas
// --------------------------------------

export function getTodayIso() {
    const parts = new Intl.DateTimeFormat(LOCALE, {
        timeZone: TIMEZONE,
        year: "numeric",
        month: "2-digit",
        day: "2-digit",
    }).formatToParts(new Date());

    const getPart = (type) =>
        parts.find((part) => part.type === type).value;

    return `${getPart("year")}-${getPart("month")}-${getPart("day")}`;
}

export function subtractDays(referenceDate, days) {
    const date = new Date(`${referenceDate}T00:00:00Z`);

    date.setUTCDate(date.getUTCDate() - days);

    return date.toISOString().slice(0, 10);
}