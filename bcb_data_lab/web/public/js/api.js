import { API_ENDPOINTS, API_TIMEOUT_MS } from "./config.js";

// --------------------------------------
// Comunicação HTTP
// --------------------------------------

async function fetchJson(url) {
    const controller = new AbortController();

    const timeoutId = setTimeout(
        () => controller.abort(),
        API_TIMEOUT_MS
    );

    try {
        const response = await fetch(url, {
            headers: {
                Accept: "application/json",
            },
            signal: controller.signal,
        });

        if (response.status === 429) {
            throw new Error(
                "Limite de consultas atingido. Tente novamente mais tarde"
            );
        }

        if (!response.ok) {
            throw new Error(
                `Não foi possível consultar os dados (HTTP ${response.status}).`
            );
        }

        const contentType =
            response.headers.get("content-type") || "";

        if (!contentType.toLowerCase().includes("application/json")) {
            throw new Error("Formato de resposta inesperado");
        }

        const data = await response.json();

        if (!Array.isArray(data)) {
            throw new Error("Formato de resposta inesperado");
        }

        return data;

    } catch (error) {
        if (error.name === "AbortError") {
            throw new Error(
                "Tempo limite da consulta excedido. Tente novamente"
            );
        }

        if (error instanceof TypeError) {
            throw new Error(
                "Não foi possível estabelecer comunicação com a API"
            );
        }

        if (error instanceof SyntaxError) {
            throw new Error(
                "A API retornou uma resposta inválida"
            );
        }

        throw error;

    } finally {
        clearTimeout(timeoutId);
    }
}

// --------------------------------------
// Indicadores econômicos
// --------------------------------------

export function fetchLatest() {
    return fetchJson(API_ENDPOINTS.latest);
}

export function fetchHistory(seriesCode, startDate, endDate) {
    const params = new URLSearchParams({
        series_code: String(seriesCode),
        start_date: startDate,
        end_date: endDate,
    });

    return fetchJson(
        `${API_ENDPOINTS.history}?${params.toString()}`
    );
}