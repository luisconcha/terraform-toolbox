\set ON_ERROR_STOP on

-- credenciais fornecidas pelo ambiente
\set etl_user ''
\set etl_password ''
\set api_user ''
\set api_password ''

\getenv etl_user POSTGRES_ETL_USER
\getenv etl_password POSTGRES_ETL_PASSWORD
\getenv api_user POSTGRES_API_USER
\getenv api_password POSTGRES_API_PASSWORD

-- valida as credenciais e a separação das identidades
SELECT (
    btrim(:'etl_user') <> ''
    AND btrim(:'etl_password') <> ''
    AND btrim(:'api_user') <> ''
    AND btrim(:'api_password') <> ''
    AND :'etl_user' <> :'api_user'
    AND :'etl_user' <> current_user
    AND :'api_user' <> current_user
) AS credentials_valid
\gset

\if :credentials_valid
\else
    DO $$ BEGIN
        RAISE EXCEPTION 'Credenciais ou identidades inválidas.';
    END $$;
\endif

BEGIN;

SET LOCAL password_encryption = 'scram-sha-256';

-- identifica o banco da conexão atual
SELECT current_database() AS database_name
\gset

-- cria a identidade ETL caso ainda não exista
SELECT format('CREATE ROLE %I', :'etl_user')
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_catalog.pg_roles
    WHERE rolname = :'etl_user'
)
\gexec

-- cria a identidade API caso ainda não exista
SELECT format('CREATE ROLE %I', :'api_user')
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_catalog.pg_roles
    WHERE rolname = :'api_user'
)
\gexec

-- configura a identidade ETL
ALTER ROLE :"etl_user" WITH
    LOGIN NOCREATEDB NOCREATEROLE
    PASSWORD :'etl_password';

-- configura a identidade API
ALTER ROLE :"api_user" WITH
    LOGIN NOCREATEDB NOCREATEROLE
    PASSWORD :'api_password';

-- permite a conexão ao banco
GRANT CONNECT ON DATABASE :"database_name"
TO :"etl_user", :"api_user";

-- padroniza o fuso horário das sessões
ALTER ROLE :"etl_user" IN DATABASE :"database_name"
SET timezone TO 'UTC';

ALTER ROLE :"api_user" IN DATABASE :"database_name"
SET timezone TO 'UTC';

COMMIT;