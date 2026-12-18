
-- permissões da identidade de serviço
\set ON_ERROR_STOP on

\getenv service_user POSTGRES_SERVICE_USER

BEGIN;

SELECT current_database() AS database_name
\gset

-- restringir privilégios públicos
REVOKE ALL ON DATABASE :"database_name" FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;

-- permitir conexão e acesso ao schema
GRANT CONNECT ON DATABASE :"database_name"
TO :"service_user";

GRANT USAGE ON SCHEMA public
TO :"service_user";

-- garantir somente os privilégios necessários
REVOKE ALL ON ALL TABLES IN SCHEMA public
FROM :"service_user";

-- leitura das dimensões
GRANT SELECT
ON public.series, public.calendar
TO :"service_user";

-- leitura e escrita das observações
GRANT SELECT, INSERT, UPDATE
ON public.observations
TO :"service_user";

-- leitura das views Gold
GRANT SELECT
ON public.vw_latest_indicators,
   public.vw_indicator_history
TO :"service_user";

-- proteger o histórico das migrations
REVOKE ALL ON public.flyway_schema_history
FROM :"service_user";

COMMIT;
