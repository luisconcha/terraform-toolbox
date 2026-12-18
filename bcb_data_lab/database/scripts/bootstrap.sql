
\set ON_ERROR_STOP on

-- credenciais fornecidas pelo ambiente
\getenv service_user POSTGRES_SERVICE_USER
\getenv service_password POSTGRES_SERVICE_PASSWORD

BEGIN;

SET LOCAL password_encryption = 'scram-sha-256';

-- identifica o banco da conexão atual
SELECT current_database() AS database_name
\gset

-- cria a identidade de serviço caso ainda não exista
SELECT format('CREATE ROLE %I', :'service_user')
WHERE NOT EXISTS (
    SELECT 1
    FROM pg_catalog.pg_roles
    WHERE rolname = :'service_user'
)
\gexec

-- configura a identidade de serviço
ALTER ROLE :"service_user" WITH
    LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE
    NOREPLICATION NOBYPASSRLS
    PASSWORD :'service_password';

-- permite a conexão ao banco
GRANT CONNECT ON DATABASE :"database_name"
TO :"service_user";

-- padroniza o fuso horário das sessões
ALTER ROLE :"service_user" IN DATABASE :"database_name"
SET timezone TO 'UTC';

COMMIT;
