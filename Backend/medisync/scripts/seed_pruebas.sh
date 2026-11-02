#!/usr/bin/env bash
# Carga los datos de prueba QA en la BD del .env (usa psql dentro de Docker; no requiere psql local).
# Uso: Backend/medisync/scripts/seed_pruebas.sh
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source <(grep -E '^(DB_URL|DB_USER|DB_PASSWORD)=' .env); set +a
URL="${DB_URL#jdbc:postgresql://}"   # host:puerto/db?params
HOSTPORT="${URL%%/*}"; REST="${URL#*/}"; DB="${REST%%\?*}"
docker run --rm -i --network host -e PGPASSWORD="$DB_PASSWORD" -e PGSSLMODE=require postgres:16-alpine \
  psql -h "${HOSTPORT%%:*}" -p "${HOSTPORT##*:}" -U "$DB_USER" -d "$DB" -v ON_ERROR_STOP=1 "$@" < scripts/seed_pruebas.sql
