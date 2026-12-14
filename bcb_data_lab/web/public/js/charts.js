import { LOCALE } from "./config.js";

import {
    formatValue,
    formatReferenceDate,
} from "./formatters.js";

let historyChart = null;
let activeIndicator = null;

// --------------------------------------
// Cores do gráfico
// --------------------------------------

function getChartColors(indicator) {
    const styles = getComputedStyle(document.documentElement);

    return {
        series: styles.getPropertyValue(
            `--${indicator.key}-color`
        ).trim(),

        text: styles.getPropertyValue(
            "--bs-body-color"
        ).trim(),

        grid: styles.getPropertyValue(
            "--bs-border-color"
        ).trim(),
    };
}

// --------------------------------------
// Ciclo de vida do gráfico
// --------------------------------------

export function destroyHistoryChart() {
    if (historyChart !== null) {
        historyChart.destroy();
    }

    historyChart = null;
    activeIndicator = null;
}

// --------------------------------------
// Renderização do gráfico
// --------------------------------------

export function renderHistoryChart(
    canvas,
    observations,
    indicator
) {
    if (typeof Chart === "undefined") {
        throw new Error(
            "Não foi possível carregar a biblioteca de gráficos"
        );
    }

    if (!(canvas instanceof HTMLCanvasElement)) {
        throw new Error("Elemento gráfico indisponível");
    }

    destroyHistoryChart();

    const colors = getChartColors(indicator);

    const labels = observations.map(({ referenceDate }) =>
        formatReferenceDate(referenceDate, indicator.frequency)
    );

    const values = observations.map(({ value }) => value);

    historyChart = new Chart(canvas, {
        type: "line",

        data: {
            labels,

            datasets: [
                {
                    label: indicator.name,
                    data: values,
                    borderColor: colors.series,
                    backgroundColor: colors.series,
                    borderWidth: 2,
                    pointRadius: values.length <= 60 ? 3 : 0,
                    pointHoverRadius: 5,
                    tension: 0,
                    fill: false,
                    spanGaps: false,
                },
            ],
        },

        options: {
            responsive: true,
            maintainAspectRatio: false,
            animation: false,
            locale: LOCALE,

            interaction: {
                mode: "index",
                intersect: false,
            },

            plugins: {
                legend: {
                    display: true,
                    labels: {
                        color: colors.text,
                    },
                },

                tooltip: {
                    callbacks: {
                        label: ({ parsed }) =>
                            `${indicator.name}: ${formatValue(
                                parsed.y,
                                indicator
                            )}`,
                    },
                },
            },

            scales: {
                x: {
                    type: "category",

                    ticks: {
                        color: colors.text,
                        autoSkip: true,
                        maxTicksLimit: 12,
                        maxRotation: 0,
                    },

                    grid: {
                        display: false,
                    },
                },

                y: {
                    beginAtZero: false,

                    title: {
                        display: true,
                        text: indicator.unit,
                        color: colors.text,
                    },

                    ticks: {
                        color: colors.text,
                        callback: (value) =>
                            formatValue(value, indicator),
                    },

                    grid: {
                        color: colors.grid,
                    },
                },
            },
        },
    });

    activeIndicator = indicator;
}

// --------------------------------------
// Atualização do tema
// --------------------------------------

export function updateHistoryChartTheme() {
    if (historyChart === null || activeIndicator === null) {
        return;
    }

    const colors = getChartColors(activeIndicator);

    const dataset = historyChart.data.datasets[0];
    const { plugins, scales } = historyChart.options;

    dataset.borderColor = colors.series;
    dataset.backgroundColor = colors.series;

    plugins.legend.labels.color = colors.text;

    scales.x.ticks.color = colors.text;

    scales.y.title.color = colors.text;
    scales.y.ticks.color = colors.text;
    scales.y.grid.color = colors.grid;

    historyChart.update("none");
}