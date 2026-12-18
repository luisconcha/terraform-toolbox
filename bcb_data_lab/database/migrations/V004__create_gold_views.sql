-- Gold: última observação disponível de cada indicador
CREATE VIEW public.vw_latest_indicators AS
SELECT DISTINCT ON (s.series_code)
    s.series_code,
    s.series_key,
    s.series_name,
    s.description,
    s.unit,
    s.frequency,
    o.reference_date,
    o.value,
    o.updated_at
FROM public.series AS s
INNER JOIN public.observations AS o
    ON o.series_code = s.series_code
ORDER BY
    s.series_code,
    o.reference_date DESC;


-- Gold: histórico dos indicadores para consumo analítico
CREATE VIEW public.vw_indicator_history AS
SELECT
    s.series_code,
    s.series_key,
    s.series_name,
    s.unit,
    s.frequency,
    o.reference_date,
    o.value
FROM public.observations AS o
INNER JOIN public.series AS s
    ON s.series_code = o.series_code;