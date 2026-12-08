# Bootstrap local del backend (Windows PowerShell).
# Desde la raíz del repo (doble clic o una sola orden):
#   .\scripts\dev-up.ps1
# Git Bash / macOS / Linux:
#   ./scripts/dev-up.sh
#
# Pasos: actualiza main → asegura Postgres → db:prepare vía bin/setup → bin/dev (puerto 3000).
# No escribe .env: solo define DATABASE_URL si hace falta (Docker / TCP en Windows).
# Defaults alineados con CI (postgres:16) y database.yml (backend_development).

$ErrorActionPreference = "Stop"

function Step([string]$Message) {
  Write-Host ""
  Write-Host "==> $Message"
}

function Die([string]$Message) {
  Write-Error "ERROR: $Message"
  exit 1
}

$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
Set-Location $RepoRoot

$ContainerName = if ($env:WLC_PG_CONTAINER) { $env:WLC_PG_CONTAINER } else { "wish-list-pg" }
$PgImage = if ($env:WLC_PG_IMAGE) { $env:WLC_PG_IMAGE } else { "postgres:16" }
$PgUser = if ($env:PGUSER) { $env:PGUSER } else { "postgres" }
$PgPassword = if ($env:PGPASSWORD) { $env:PGPASSWORD } else { "postgres" }
$PgHost = if ($env:PGHOST) { $env:PGHOST } else { "localhost" }
$PgPort = if ($env:PGPORT) { $env:PGPORT } else { "5432" }
$PgDb = if ($env:PGDATABASE) { $env:PGDATABASE } else { "backend_development" }
$DefaultDatabaseUrl = "postgres://${PgUser}:${PgPassword}@${PgHost}:${PgPort}/${PgDb}"

# --- 1) Git ---
Step "1/4 Verificar git y actualizar main"

try {
  git rev-parse --is-inside-work-tree | Out-Null
} catch {
  Die "No estás dentro de un repositorio git."
}

$remoteUrl = ""
try { $remoteUrl = (git remote get-url origin).Trim() } catch { $remoteUrl = "" }
if (-not $remoteUrl) {
  Die "No hay remote 'origin'. Configura origin (ej. jotadugarte/wish-list-community)."
}
Write-Host "Remote origin: $remoteUrl"
if ($remoteUrl -notmatch "wish-list-community") {
  Die "origin no parece wish-list-community (recibido: $remoteUrl)."
}

$status = git status --porcelain
if ($status) {
  Die "El working tree tiene cambios sin commitear. Guarda o descarta cambios y vuelve a intentar."
}

git fetch origin main
git checkout main
git pull --ff-only origin main
$sha = (git rev-parse --short HEAD).Trim()
Write-Host "main actualizado en $sha"

# --- 2) Postgres ---
Step "2/4 Postgres (env + servicio)"

Write-Host "Defaults documentados (sin pelear con database.yml):"
Write-Host "  database.yml development → database: backend_development"
Write-Host "  Docker opcional → $PgImage user=$PgUser password=$PgPassword db=$PgDb port=$PgPort"
Write-Host "  En Windows/TCP: DATABASE_URL=$DefaultDatabaseUrl"

function Test-PostgresPort {
  try {
    $client = New-Object System.Net.Sockets.TcpClient
    $iar = $client.BeginConnect($PgHost, [int]$PgPort, $null, $null)
    $ok = $iar.AsyncWaitHandle.WaitOne(800)
    if ($ok -and $client.Connected) {
      $client.EndConnect($iar) | Out-Null
      $client.Close()
      return $true
    }
    $client.Close()
    return $false
  } catch {
    return $false
  }
}

function Ensure-DatabaseUrl {
  if (-not $env:DATABASE_URL) {
    $env:DATABASE_URL = $DefaultDatabaseUrl
    Write-Host "Export DATABASE_URL=$($env:DATABASE_URL)"
  } else {
    Write-Host "Usando DATABASE_URL ya definida en el entorno."
  }
}

$dockerAvailable = $false
try {
  docker version *> $null
  if ($LASTEXITCODE -eq 0) { $dockerAvailable = $true }
} catch {
  $dockerAvailable = $false
}

if (Test-PostgresPort) {
  Write-Host "Postgres ya responde en ${PgHost}:${PgPort}."
  # Windows no usa socket Unix; conviene DATABASE_URL / TCP.
  Ensure-DatabaseUrl
} elseif ($dockerAvailable) {
  Write-Host "Postgres no responde. Intentando Docker ($PgImage)..."
  $existing = docker ps -a --format "{{.Names}}" | Where-Object { $_ -eq $ContainerName }
  if ($existing) {
    docker start $ContainerName | Out-Null
    Write-Host "Contenedor existente iniciado: $ContainerName"
  } else {
    docker run -d --name $ContainerName `
      -e "POSTGRES_USER=$PgUser" `
      -e "POSTGRES_PASSWORD=$PgPassword" `
      -e "POSTGRES_DB=$PgDb" `
      -p "${PgPort}:5432" `
      $PgImage | Out-Null
    Write-Host "Contenedor creado: $ContainerName"
  }
  $ready = $false
  for ($i = 0; $i -lt 30; $i++) {
    if (Test-PostgresPort) { $ready = $true; break }
    Start-Sleep -Seconds 1
  }
  if (-not $ready) {
    Die "Docker arrancó $ContainerName pero Postgres no responde en ${PgHost}:${PgPort}."
  }
  Ensure-DatabaseUrl
} else {
  Die "Postgres no responde en ${PgHost}:${PgPort} y Docker no está disponible. Instala PostgreSQL 16 o Docker Desktop y reintenta."
}

# --- 3 + 4) setup + server ---
Step "3/4 Dependencias + migraciones (backend/bin/setup → db:prepare)"
$portLabel = if ($env:PORT) { $env:PORT } else { "3000" }
Step "4/4 Arrancar servidor de desarrollo (bin/dev, PORT=$portLabel)"

Set-Location (Join-Path $RepoRoot "backend")

# bin/setup es Ruby; en Windows suele existir ruby en PATH si el entorno Rails está listo.
if (-not (Get-Command ruby -ErrorAction SilentlyContinue)) {
  Die "No se encontró 'ruby' en PATH. Instala Ruby 3.3+ y vuelve a ejecutar."
}
if (-not (Get-Command bundle -ErrorAction SilentlyContinue)) {
  Die "No se encontró 'bundle' en PATH. Instala Bundler y vuelve a ejecutar."
}

& ruby ".\bin\setup"
exit $LASTEXITCODE
