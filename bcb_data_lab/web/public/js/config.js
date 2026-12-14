// --------------------------------------
// Endpoints da API
// --------------------------------------

export const API_ENDPOINTS = Object.freeze({
    latest: "/api/indicators/latest",
    history: "/api/indicators/history",
});

// --------------------------------------
// Indicadores econômicos
// --------------------------------------

export const INDICATORS = Object.freeze({
    1: {
        key: "usd",
        name: "Dólar PTAX",
        unit: "BRL/USD",
        decimals: 4,
        frequency: "daily",
    },
    432: {
        key: "selic",
        name: "Meta Selic",
        unit: "% a.a.",
        decimals: 2,
        frequency: "daily",
    },
    433: {
        key: "ipca",
        name: "IPCA mensal",
        unit: "% a.m.",
        decimals: 2,
        frequency: "monthly",
    },
});

// --------------------------------------
// Configurações da aplicação
// --------------------------------------

export const HISTORY_DEFAULT_DAYS = 365;
export const DEFAULT_SERIES_CODE = 432;
export const API_TIMEOUT_MS = 15000;

export const LOCALE = "pt-BR";
export const TIMEZONE = "America/Sao_Paulo";

// --------------------------------------
// Configurações de tema
// --------------------------------------

export const THEME_STORAGE_KEY = "bcb-data-lab-theme";
export const DEFAULT_THEME = "dark";