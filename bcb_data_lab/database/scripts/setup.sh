#!/bin/bash
set -euo pipefail

# executar a partir da raiz do projeto
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

# carregar configurações externas
set -a
source config/.env
set +a

# executor do docker compose
compose() {
	docker compose --env-file config/.env "$@"
}

# executor dos arquivos SQL administrativos
sql() {
	compose exec -T "$@" db \
		psql -X \
		-U "$POSTGRES_USER" \
		-d "$POSTGRES_DB" \
		-v ON_ERROR_STOP=1
}

# executor temporário do flyway
flyway() {
	export FLYWAY_URL="jdbc:postgresql://db:5432/${POSTGRES_DB}"
	export FLYWAY_USER="${POSTGRES_USER}"
	export FLYWAY_PASSWORD="${POSTGRES_PASSWORD}"

	docker run --rm \
		--network "${PROJECT_PREFIX}-${PROJECT_NAME}-${APP_ENV}_default" \
		--cpus="${FLYWAY_CPUS}" \
		--memory="${FLYWAY_MEM_LIMIT}" \
		--memory-swap="${FLYWAY_MEM_LIMIT}" \
		--pids-limit="${FLYWAY_PIDS_LIMIT}" \
		-e FLYWAY_URL \
		-e FLYWAY_USER \
		-e FLYWAY_PASSWORD \
		-v "$(pwd)/database/migrations:/flyway/sql:ro" \
		"redgate/flyway:${FLYWAY_VERSION}" \
		-locations=filesystem:/flyway/sql \
		-schemas=public \
		-defaultSchema=public \
		-cleanDisabled=true \
		-baselineOnMigrate=false \
		"$@"
}

echo "[1/5] Inicializando PostgreSQL......"
compose up -d --wait db

echo "[2/5] Configurando identidade de serviço......"
sql -e POSTGRES_SERVICE_USER \
	-e POSTGRES_SERVICE_PASSWORD \
	<database/scripts/bootstrap.sql

echo "[3/5] Aplicando migrations......"
flyway migrate

echo "[4/5] Configurando permissões......"
sql -e POSTGRES_SERVICE_USER \
	<database/scripts/permissions.sql

echo "[5/5] Validando migrations......"
flyway validate

echo "Banco de dados preparado com sucesso!"
