#!/usr/bin/env bash
# Arranca el backend local: pull main → Postgres nativo → migrate → servidor.
# Uso: ./scripts/dev-local.sh
# Clave en scripts/dev-local.env (ignorado por git). Primera vez: se crea desde el example.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
ENV_FILE="$ROOT/scripts/dev-local.env"
EXAMPLE_FILE="$ROOT/scripts/dev-local.env.example"

if [[ ! -f "$ENV_FILE" ]]; then
  if [[ -f "$EXAMPLE_FILE" ]]; then
    cp "$EXAMPLE_FILE" "$ENV_FILE"
  else
    cat > "$ENV_FILE" <<'EOT'
PGHOST=127.0.0.1
PGPORT=5432
PGUSER=postgres
PGPASSWORD=cambia_esta_clave
PGDATABASE=backend_development
PORT=3000
EOT
  fi
  echo "==> Creé scripts/dev-local.env. Edita PGPASSWORD y vuelve a correr." >&2
  exit 1
fi

echo "==> Cargando scripts/dev-local.env"
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

PGHOST="${PGHOST:-127.0.0.1}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:-postgres}"
PGDATABASE="${PGDATABASE:-backend_development}"
PORT="${PORT:-3000}"
: "${PGPASSWORD:?Falta PGPASSWORD en scripts/dev-local.env}"
export PGHOST PGPORT PGUSER PGPASSWORD PGDATABASE PORT
export DATABASE_URL="postgres://${PGUSER}:${PGPASSWORD}@${PGHOST}:${PGPORT}/${PGDATABASE}"

echo "==> Repo: $ROOT"
echo "==> DATABASE_URL: postgres://${PGUSER}:****@${PGHOST}:${PGPORT}/${PGDATABASE}"

if [[ "${SKIP_PULL:-}" != "1" ]]; then
  echo "==> git fetch + checkout main + pull"
  git fetch origin main
  git checkout main
  git pull --ff-only origin main
fi

echo "==> Esperando Postgres en ${PGHOST}:${PGPORT}..."
ready=0
for _ in $(seq 1 15); do
  if (echo >/dev/tcp/"$PGHOST"/"$PGPORT") >/dev/null 2>&1; then
    ready=1
    break
  fi
  sleep 1
done
if [[ "$ready" != "1" ]]; then
  echo "ERROR: Postgres no escucha en ${PGHOST}:${PGPORT}. Arranca el servicio local e inténtalo de nuevo." >&2
  exit 1
fi

cd "$ROOT/backend"

echo "==> bundle install"
bundle check >/dev/null 2>&1 || bundle install

echo "==> db:prepare (crea/migra)"
bundle exec rails db:prepare

echo "==> Servidor en http://${PGHOST}:${PORT}"
export RUBY_DEBUG_OPEN=true RUBY_DEBUG_LAZY=true
exec bundle exec rails server -b "$PGHOST" -p "$PORT"
