#!/usr/bin/env bash
# Bootstrap local del backend (Git Bash / macOS / Linux).
# Desde la raíz del repo:
#   ./scripts/dev-up.sh
# Windows (PowerShell): .\scripts\dev-up.ps1
#
# Pasos: actualiza main → asegura Postgres → db:prepare vía bin/setup → bin/dev (puerto 3000).
# No inventa .env: solo exporta DATABASE_URL si hace falta (Docker o vars ya presentes).
# database.yml development usa backend_development sin host/password (socket Unix).
# En Windows o con Docker se documentan defaults abajo.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

CONTAINER_NAME="${WLC_PG_CONTAINER:-wish-list-pg}"
PG_IMAGE="${WLC_PG_IMAGE:-postgres:16}"
# Defaults alineados con CI (postgres:16) y database.yml (backend_development).
PG_USER="${PGUSER:-postgres}"
PG_PASSWORD="${PGPASSWORD:-postgres}"
PG_HOST="${PGHOST:-localhost}"
PG_PORT="${PGPORT:-5432}"
PG_DB="${PGDATABASE:-backend_development}"
DEFAULT_DATABASE_URL="postgres://${PG_USER}:${PG_PASSWORD}@${PG_HOST}:${PG_PORT}/${PG_DB}"

step() { printf '\n==> %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# --- 1) Git: árbol limpio + main actualizado ---
step "1/4 Verificar git y actualizar main"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  die "No estás dentro de un repositorio git."
fi

REMOTE_URL="$(git remote get-url origin 2>/dev/null || true)"
if [[ -z "$REMOTE_URL" ]]; then
  die "No hay remote 'origin'. Configura origin (ej. jotadugarte/wish-list-community)."
fi
printf 'Remote origin: %s\n' "$REMOTE_URL"
if [[ "$REMOTE_URL" != *wish-list-community* ]]; then
  die "origin no parece wish-list-community (recibido: $REMOTE_URL)."
fi

if [[ -n "$(git status --porcelain)" ]]; then
  die "El working tree tiene cambios sin commitear. Guarda o descarta cambios y vuelve a intentar."
fi

git fetch origin main
git checkout main
git pull --ff-only origin main
printf 'main actualizado en %s\n' "$(git rev-parse --short HEAD)"

# --- 2) Postgres ---
step "2/4 Postgres (env + servicio)"

printf 'Defaults documentados (sin pelear con database.yml):\n'
printf '  database.yml development → database: backend_development (sin host/password por defecto)\n'
printf '  Docker opcional → %s user=%s password=%s db=%s port=%s\n' \
  "$PG_IMAGE" "$PG_USER" "$PG_PASSWORD" "$PG_DB" "$PG_PORT"
printf '  Si usas Docker/TCP: DATABASE_URL=%s\n' "$DEFAULT_DATABASE_URL"

port_open() {
  if command -v pg_isready >/dev/null 2>&1; then
    pg_isready -h "$PG_HOST" -p "$PG_PORT" >/dev/null 2>&1
    return $?
  fi
  # Fallback sin cliente pg: prueba TCP.
  if command -v nc >/dev/null 2>&1; then
    nc -z "$PG_HOST" "$PG_PORT" >/dev/null 2>&1
    return $?
  fi
  (echo >/dev/tcp/"$PG_HOST"/"$PG_PORT") >/dev/null 2>&1
}

ensure_database_url_for_tcp() {
  if [[ -z "${DATABASE_URL:-}" ]]; then
    export DATABASE_URL="$DEFAULT_DATABASE_URL"
    printf 'Export DATABASE_URL=%s\n' "$DATABASE_URL"
  else
    printf 'Usando DATABASE_URL ya definida en el entorno.\n'
  fi
}

if port_open; then
  printf 'Postgres ya responde en %s:%s.\n' "$PG_HOST" "$PG_PORT"
  # En Windows/Git Bash suele hacer falta TCP + credenciales; si PG* o DATABASE_URL
  # ya están, respétalas. Si no y el host no es socket implícito, exporta defaults Docker/TCP.
  if [[ -n "${DATABASE_URL:-}" || -n "${PGPASSWORD:-}" || "${OSTYPE:-}" == msys* || "${OSTYPE:-}" == cygwin* ]]; then
    ensure_database_url_for_tcp
  else
    printf 'Sin DATABASE_URL: se usan defaults de database.yml (socket / rol OS).\n'
  fi
elif command -v docker >/dev/null 2>&1; then
  printf 'Postgres no responde. Intentando Docker (%s)...\n' "$PG_IMAGE"
  if docker ps -a --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
    docker start "$CONTAINER_NAME" >/dev/null
    printf 'Contenedor existente iniciado: %s\n' "$CONTAINER_NAME"
  else
    docker run -d --name "$CONTAINER_NAME" \
      -e "POSTGRES_USER=$PG_USER" \
      -e "POSTGRES_PASSWORD=$PG_PASSWORD" \
      -e "POSTGRES_DB=$PG_DB" \
      -p "${PG_PORT}:5432" \
      "$PG_IMAGE" >/dev/null
    printf 'Contenedor creado: %s\n' "$CONTAINER_NAME"
  fi
  for _ in $(seq 1 30); do
    if port_open; then
      break
    fi
    sleep 1
  done
  port_open || die "Docker arrancó $CONTAINER_NAME pero Postgres no responde en ${PG_HOST}:${PG_PORT}."
  ensure_database_url_for_tcp
else
  die "Postgres no responde en ${PG_HOST}:${PG_PORT} y Docker no está disponible. Instala PostgreSQL 16 o Docker y reintenta."
fi

# --- 3 + 4) Migrar y servidor vía bin/setup (idempotente) ---
step "3/4 Dependencias + migraciones (backend/bin/setup → db:prepare)"
step "4/4 Arrancar servidor de desarrollo (bin/dev, PORT=${PORT:-3000})"

cd "$REPO_ROOT/backend"
exec bin/setup
