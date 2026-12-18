import {
    API_TIMEOUT_MS,
    INDICATORS,
    HISTORY_DEFAULT_DAYS,
    DEFAULT_SERIES_CODE,
    DEFAULT_THEME,
    THEME_STORAGE_KEY,
} from "./config.js";

import {
    toNumericValue,
    formatValue,
    isValidIsoDate,
    formatReferenceDate,
    getTodayIso,
    subtractDays,
} from "./formatters.js";

import { fetchLatest, fetchHistory } from "./api.js";

import {
    renderHistoryChart,
    destroyHistoryChart,
    updateHistoryChartTheme,
} from "./charts.js";

// --------------------------------------
// Aplicação Vue.js
// --------------------------------------

export function mountDashboard() {
    const {
        createApp,
        ref,
        reactive,
        computed,
        watch,
        onMounted,
        onUnmounted,
    } = Vue;

    return createApp({
        setup() {
            // --------------------------------------
            // Estado da aplicação
            // --------------------------------------

            const today = getTodayIso();

            const theme = ref(DEFAULT_THEME);
            const historyCanvas = ref(null);

            const indicators = reactive(
                Object.entries(INDICATORS).map(([code, config]) => ({
                    code: Number(code),
                    ...config,
                    value: "—",
                    referenceDate: "—",
                }))
            );

            const filters = reactive({
                seriesCode: DEFAULT_SERIES_CODE,
                startDate: subtractDays(today, HISTORY_DEFAULT_DAYS - 1),
                endDate: today,
            });

            const latest = reactive({
                loading: false,
                message: "Aguardando carregamento...",
                state: "secondary",
            });

            const history = reactive({
                loading: false,
                message: "Aguardando carregamento...",
                state: "secondary",
                summary: "",
            });

            // --------------------------------------
            // Estados derivados
            // --------------------------------------

            const themeLabel = computed(() =>
                theme.value === "dark" ? "☀ Light" : "☾ Dark"
            );

            const themeAriaLabel = computed(() =>
                theme.value === "dark"
                    ? "Ativar tema claro"
                    : "Ativar tema escuro"
            );

            // --------------------------------------
            // Gerenciamento de temas
            // --------------------------------------

            function initializeTheme() {
                try {
                    const saved = localStorage.getItem(
                        THEME_STORAGE_KEY
                    );

                    if (["light", "dark"].includes(saved)) {
                        theme.value = saved;
                    }
                } catch {
                    // Mantém o tema padrão.
                }

                applyTheme(theme.value);
            }

            function applyTheme(value) {
                document.documentElement.dataset.bsTheme = value;

                updateHistoryChartTheme();
            }

            function toggleTheme() {
                theme.value =
                    theme.value === "dark" ? "light" : "dark";
            }

            watch(theme, (value) => {
                applyTheme(value);

                try {
                    localStorage.setItem(THEME_STORAGE_KEY, value);
                } catch {
                    // A aplicação funciona sem persistência local.
                }
            });

            // --------------------------------------
            // Estados das consultas
            // --------------------------------------

            function setStatus(target, message, state = "secondary") {
                target.message = message;
                target.state = state;
            }

            function resetIndicators() {
                for (const indicator of indicators) {
                    indicator.value = "—";
                    indicator.referenceDate = "—";
                }
            }

            // --------------------------------------
            // Últimos indicadores
            // --------------------------------------

            async function loadLatestIndicators() {
                if (latest.loading) return;

                latest.loading = true;

                resetIndicators();
                setStatus(latest, "Consultando os últimos indicadores...");

                try {
                    const data = await fetchLatest();

                    let count = 0;

                    for (const indicator of indicators) {
                        const observation = data.find(
                            (item) =>
                                Number(item?.series_code) === indicator.code
                        );

                        if (!observation) continue;

                        const value = formatValue(
                            observation.value,
                            indicator
                        );

                        const referenceDate = formatReferenceDate(
                            observation.reference_date,
                            indicator.frequency
                        );

                        if (value === "—" || referenceDate === "—") {
                            continue;
                        }

                        indicator.value = value;
                        indicator.referenceDate = referenceDate;

                        count++;
                    }

                    if (count === 0) {
                        setStatus(
                            latest,
                            "Nenhuma observação disponível.",
                            "warning"
                        );
                    } else if (count < indicators.length) {
                        setStatus(
                            latest,
                            `${count} de ${indicators.length} indicadores disponíveis.`,
                            "warning"
                        );
                    } else {
                        setStatus(
                            latest,
                            `${count} indicadores recuperados com sucesso.`,
                            "success"
                        );
                    }
                } catch (error) {
                    setStatus(latest, error.message, "danger");
                } finally {
                    latest.loading = false;
                }
            }

            // --------------------------------------
            // Validação dos filtros
            // --------------------------------------

            function validateFilters() {
                const { seriesCode, startDate, endDate } = filters;

                if (!Object.hasOwn(INDICATORS, seriesCode)) {
                    throw new Error("Selecione um indicador válido.");
                }

                if (!isValidIsoDate(startDate) ||
                    !isValidIsoDate(endDate)) {
                    throw new Error("Informe datas válidas.");
                }

                if (startDate > endDate) {
                    throw new Error(
                        "A data inicial não pode ser posterior à data final."
                    );
                }

                if (endDate > getTodayIso()) {
                    throw new Error(
                        "O período não pode incluir datas futuras."
                    );
                }
            }

            // --------------------------------------
            // Normalização do histórico
            // --------------------------------------

            function normalizeHistory(data, seriesCode) {
                return data.map((item) => {
                    const value = toNumericValue(item?.value);
                    const referenceDate = item?.reference_date;

                    if (
                        Number(item?.series_code) !== Number(seriesCode) ||
                        value === null ||
                        !isValidIsoDate(referenceDate)
                    ) {
                        throw new Error(
                            "O histórico contém observações inválidas."
                        );
                    }

                    return { referenceDate, value };
                }).sort((a, b) =>
                    a.referenceDate.localeCompare(b.referenceDate)
                );
            }

            // --------------------------------------
            // Histórico dos indicadores
            // --------------------------------------

            async function loadIndicatorHistory() {
                if (history.loading) return;

                destroyHistoryChart();

                history.summary = "";

                try {
                    validateFilters();
                } catch (error) {
                    setStatus(history, error.message, "warning");
                    return;
                }

                history.loading = true;

                setStatus(history, "Consultando o histórico...");

                try {
                    const { seriesCode, startDate, endDate } = filters;

                    const data = await fetchHistory(
                        seriesCode,
                        startDate,
                        endDate
                    );

                    if (data.length === 0) {
                        setStatus(
                            history,
                            "Nenhuma observação encontrada no período selecionado.",
                            "warning"
                        );
                        return;
                    }

                    const observations = normalizeHistory(data, seriesCode);
                    const indicator = INDICATORS[seriesCode];

                    renderHistoryChart(
                        historyCanvas.value,
                        observations,
                        indicator
                    );

                    const firstDate = formatReferenceDate(
                        observations[0].referenceDate,
                        indicator.frequency
                    );

                    const lastDate = formatReferenceDate(
                        observations.at(-1).referenceDate,
                        indicator.frequency
                    );

                    history.summary =
                        `${indicator.name} | Unidade: ${indicator.unit} | ` +
                        `Período observado: ${firstDate} a ${lastDate}`;

                    setStatus(
                        history,
                        `${observations.length} observações recuperadas com sucesso.`,
                        "success"
                    );
                } catch (error) {
                    destroyHistoryChart();

                    setStatus(history, error.message, "danger");
                } finally {
                    history.loading = false;
                }
            }

            // --------------------------------------
            // Ciclo de vida da aplicação
            // --------------------------------------

            onMounted(() => {
                initializeTheme();

                loadLatestIndicators();
                loadIndicatorHistory();
            });

            onUnmounted(destroyHistoryChart);

            // --------------------------------------
            // Interface pública do template
            // --------------------------------------

            return {
                today,
                theme,
                themeLabel,
                themeAriaLabel,
                indicators,
                filters,
                latest,
                history,
                historyCanvas,
                toggleTheme,
                loadLatestIndicators,
                loadIndicatorHistory,
            };
        },
    }).mount("#app");
}

// --------------------------------------
// Inicialização da aplicação
// --------------------------------------

mountDashboard();