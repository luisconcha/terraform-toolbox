
-- seeding: catálogo das séries econômicas do BCB/SGS
INSERT INTO public.series (
    series_code,
    series_key,
    series_name,
    description,
    unit,
    frequency,
    calendar_type,
    source_url
)
VALUES
(
    432,
    'selic_target',
    'Meta da taxa Selic',
    'Meta da taxa básica de juros definida pelo Copom',
    '% a.a.',
    'daily',
    'calendar_days',
    'https://api.bcb.gov.br/dados/serie/bcdata.sgs.432/dados'
),
(
    433,
    'ipca_monthly',
    'IPCA mensal',
    'Variação mensal do Índice Nacional de Preços ao Consumidor Amplo',
    '% a.m.',
    'monthly',
    'month_start',
    'https://api.bcb.gov.br/dados/serie/bcdata.sgs.433/dados'
),
(
    1,
    'usd_brl_sell',
    'Dólar americano - venda',
    'Taxa de câmbio PTAX de venda do dólar americano',
    'BRL/USD',
    'daily',
    'fx_calendar',
    'https://api.bcb.gov.br/dados/serie/bcdata.sgs.1/dados'
)
ON CONFLICT (series_code) DO NOTHING;

-- seeding: população da dimensão calendário
INSERT INTO public.calendar (
    calendar_date,
    year,
    semester,
    quarter,
    month,
    month_name,
    month_name_short,
    year_month,
    day_of_month,
    day_of_year,
    iso_week,
    iso_year,
    day_of_week,
    day_name,
    day_name_short,
    is_weekend,
    is_month_start,
    is_month_end,
    is_leap_year
)
SELECT
    d::DATE,
    EXTRACT(YEAR FROM d)::SMALLINT,
    CASE WHEN EXTRACT(MONTH FROM d) <= 6 THEN 1 ELSE 2 END,
    EXTRACT(QUARTER FROM d)::SMALLINT,
    EXTRACT(MONTH FROM d)::SMALLINT,
    (ARRAY[
        'Janeiro', 'Fevereiro', 'Março',
        'Abril', 'Maio', 'Junho',
        'Julho', 'Agosto', 'Setembro',
        'Outubro', 'Novembro', 'Dezembro'
    ])[EXTRACT(MONTH FROM d)::INTEGER],
    (ARRAY[
        'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
        'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'
    ])[EXTRACT(MONTH FROM d)::INTEGER],
    TO_CHAR(d, 'YYYY-MM'),
    EXTRACT(DAY FROM d)::SMALLINT,
    EXTRACT(DOY FROM d)::SMALLINT,
    EXTRACT(WEEK FROM d)::SMALLINT,
    EXTRACT(ISOYEAR FROM d)::SMALLINT,
    EXTRACT(ISODOW FROM d)::SMALLINT,
    (ARRAY[
        'Segunda-feira', 'Terça-feira',
        'Quarta-feira', 'Quinta-feira',
        'Sexta-feira', 'Sábado', 'Domingo'
    ])[EXTRACT(ISODOW FROM d)::INTEGER],
    (ARRAY[
        'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'
    ])[EXTRACT(ISODOW FROM d)::INTEGER],
    EXTRACT(ISODOW FROM d) IN (6, 7),
    EXTRACT(DAY FROM d) = 1,
    EXTRACT(DAY FROM d + INTERVAL '1 day') = 1,
    EXTRACT(DAY FROM MAKE_DATE(
        EXTRACT(YEAR FROM d)::INTEGER, 3, 1
    ) - INTERVAL '1 day') = 29
FROM GENERATE_SERIES(
    TIMESTAMP '2020-01-01',
    TIMESTAMP '2050-12-31',
    INTERVAL '1 day'
) AS calendar(d)
ON CONFLICT (calendar_date) DO NOTHING;
