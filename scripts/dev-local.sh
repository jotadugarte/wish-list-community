#!/usr/bin/env bash
# Arranca el backend local: pull main → Postgres env → migrate → servidor.
# Uso (Git Bash / macOS / Linux), desde la raíz del repo:
#   ./scripts/dev-local.sh
#
# Variables opcionales (defaults pensados para Windows + Postgres local):
#   PGHOST PGPORT PGUSER PGPASSWORD PGDATABASE PORT SKIP_PULL SKIP_DOCKER

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

PGHOST="${PGHOST:-localhost}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:-postgres}"
PGPASSWORD="${PGPASSWORD:-postgres}"
PGDATABASE="${PGDATABASE:-backend_development}"
PORT="${PORT:-3000}"
export PGHOST PGPORT PGUSER PGPASSWORD PGDATABASE PORT
export DATABASE_URL="${DATABASE_URL:-postgres://${PGUSER}:${PGPASSWORD}@${PGHOST}:${PGPORT}/${PGDATABASE}}"

echo "==> Repo: $ROOT"
echo "==> DATABASE_URL: postgres://${PGUSER}:****@${PGHOST}:${PGPORT}/${PGDATABASE}"

if [[ "${SKIP_PULL:-}" != "1" ]]; then
  echo "==> git fetch + checkout main + pull"
  git fetch origin main
  git checkout main
  git pull --ff-only origin main
fi

if [[ "${SKIP_DOCKER:-}" != "1" ]] && command -v docker >/dev/null 2>&1; then
  if ! docker ps --format '{{.Names}}' 2>/dev/null | grep -qx 'wlc-postgres'; then
    if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx 'wlc-postgres'; then
      echo "==> Arrancando contenedor wlc-postgres"
      docker start wlc-postgres >/dev/null
    else
      echo "==> Creando Postgres 16 (docker: wlc-postgres)"
      docker run -d --name wlc-postgres \
        -e POSTGRES_USER="$PGUSER" \
        -e POSTGRES_PASSWORD="$PGPASSWORD" \
        -e POSTGRES_DB="$PGDATABASE" \
        -p "${PGPORT}:5432" \
        postgres:16 >/dev/null
    fi
    echo "==> Esperando a que Postgres acepte conexiones..."
    for _ in $(seq 1 30); do
      if docker exec wlc-postgres pg_isready -U "$PGUSER" >/dev/null 2>&1; then
        break
      fi
      sleep 1
    done
  else
    echo "==> Postgres docker ya está corriendo (wlc-postgres)"
  fi
else
  echo "==> Docker omitido; se usa Postgres en ${PGHOST}:${PGPORT}"
fi

cd "$ROOT/backend"

if ! command -v bundle >/dev/null 2>&1; then
  echo "ERROR: no está 'bundle' en el PATH (instala Ruby + Bundler)."
  exit 1
fi

echo "==> bundle install"
bundle check >/dev/null 2>&1 || bundle install

echo "==> db:prepare (crea/migra)"
bin/rails db:prepare

echo "==> Servidor en http://localhost:${PORT}"
exec bin/dev
