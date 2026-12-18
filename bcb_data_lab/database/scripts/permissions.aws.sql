-- permissões das identidades ETL e API
\set ON_ERROR_STOP on

\getenv etl_user POSTGRES_ETL_USER
\getenv api_user POSTGRES_API_USER

BEGIN;

SELECT current_database() AS database_name
\gset

-- restringir privilégios públicos
REVOKE ALL ON DATABASE :"database_name" FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;

-- permitir conexão e acesso ao schema
GRANT CONNECT ON DATABASE :"database_name"
TO :"etl_user", :"api_user";

GRANT USAGE ON SCHEMA public
TO :"etl_user", :"api_user";

-- garantir somente os privilégios necessários
REVOKE ALL ON ALL TABLES IN SCHEMA public
FROM :"etl_user", :"api_user";

-- ETL: leitura das dimensões
GRANT SELECT
ON public.series, public.calendar
TO :"etl_user";

-- ETL: leitura e escrita das observações
GRANT SELECT, INSERT, UPDATE
ON public.observations
TO :"etl_user";

-- API: leitura das views Gold
GRANT SELECT
ON public.vw_latest_indicators,
   public.vw_indicator_history
TO :"api_user";

COMMIT;