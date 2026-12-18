#!/bin/bash
set -euo pipefail

# executar a partir da raiz do projeto
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

# configuração da conexão PostgreSQL
export PGHOST="${POSTGRES_HOST}"
export PGPORT="${POSTGRES_HOST_PORT}"
export PGDATABASE="${POSTGRES_DB}"
export PGUSER="${POSTGRES_USER}"
export PGPASSWORD="${POSTGRES_PASSWORD}"
export PGSSLMODE="${POSTGRES_SSLMODE:-verify-full}"
export PGSSLROOTCERT="${POSTGRES_SSLROOTCERT}"

# configuração da conexão Flyway
export FLYWAY_URL="jdbc:postgresql://${PGHOST}:${PGPORT}/${PGDATABASE}?sslmode=${PGSSLMODE}&sslrootcert=${PGSSLROOTCERT}"
export FLYWAY_USER="${PGUSER}"
export FLYWAY_PASSWORD="${PGPASSWORD}"

# configuração das migrations
export FLYWAY_LOCATIONS="filesystem:database/migrations"
export FLYWAY_SCHEMAS=public
export FLYWAY_DEFAULT_SCHEMA=public
export FLYWAY_CLEAN_DISABLED=true
export FLYWAY_BASELINE_ON_MIGRATE=false

echo "[1/4] Configurando identidades ETL e API......"
psql -X -f database/scripts/bootstrap.aws.sql

echo "[2/4] Aplicando migrations......"
flyway migrate

echo "[3/4] Configurando permissões......"
psql -X -f database/scripts/permissions.aws.sql

echo "[4/4] Validando migrations......"
flyway validate

echo "Banco de dados preparado com sucesso!"
