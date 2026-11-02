#!/usr/bin/env bash
# Crea las cuentas de Auth de los usuarios QA y las vincula en la BD. Contraseña: $QA_PASSWORD (def. QaMedisync2026!)
set -euo pipefail
cd "$(dirname "$0")/.."
python3 -I scripts/seed_auth.py > /tmp/seed_auth.sql
set -a; source <(grep -E '^(DB_URL|DB_USER|DB_PASSWORD)=' .env); set +a
URL="${DB_URL#jdbc:postgresql://}"; HOSTPORT="${URL%%/*}"; REST="${URL#*/}"; DB="${REST%%\?*}"
docker run --rm -i --network host -e PGPASSWORD="$DB_PASSWORD" -e PGSSLMODE=require postgres:16-alpine \
  psql -h "${HOSTPORT%%:*}" -p "${HOSTPORT##*:}" -U "$DB_USER" -d "$DB" -v ON_ERROR_STOP=1 < /tmp/seed_auth.sql
rm -f /tmp/seed_auth.sql
