# Arranca el backend local: pull main → Postgres env → migrate → servidor.
# Uso (PowerShell), desde la raíz del repo:
#   .\scripts\dev-local.ps1
#
# Opcionales: $env:PGHOST, PGPORT, PGUSER, PGPASSWORD, PGDATABASE, PORT, SKIP_PULL=1, SKIP_DOCKER=1

$ErrorActionPreference = "Stop"
$Root = Resolve-Path (Join-Path $PSScriptRoot "..")
Set-Location $Root

$env:PGHOST = if ($env:PGHOST) { $env:PGHOST } else { "localhost" }
$env:PGPORT = if ($env:PGPORT) { $env:PGPORT } else { "5432" }
$env:PGUSER = if ($env:PGUSER) { $env:PGUSER } else { "postgres" }
$env:PGPASSWORD = if ($env:PGPASSWORD) { $env:PGPASSWORD } else { "postgres" }
$env:PGDATABASE = if ($env:PGDATABASE) { $env:PGDATABASE } else { "backend_development" }
$env:PORT = if ($env:PORT) { $env:PORT } else { "3000" }
if (-not $env:DATABASE_URL) {
  $env:DATABASE_URL = "postgres://$($env:PGUSER):$($env:PGPASSWORD)@$($env:PGHOST):$($env:PGPORT)/$($env:PGDATABASE)"
}

Write-Host "==> Repo: $Root"
Write-Host "==> DATABASE_URL: postgres://$($env:PGUSER):****@$($env:PGHOST):$($env:PGPORT)/$($env:PGDATABASE)"

if ($env:SKIP_PULL -ne "1") {
  Write-Host "==> git fetch + checkout main + pull"
  git fetch origin main
  git checkout main
  git pull --ff-only origin main
}

$docker = Get-Command docker -ErrorAction SilentlyContinue
if ($env:SKIP_DOCKER -ne "1" -and $docker) {
  $names = docker ps --format "{{.Names}}" 2>$null
  if ($names -notcontains "wlc-postgres") {
    $all = docker ps -a --format "{{.Names}}" 2>$null
    if ($all -contains "wlc-postgres") {
      Write-Host "==> Arrancando contenedor wlc-postgres"
      docker start wlc-postgres | Out-Null
    } else {
      Write-Host "==> Creando Postgres 16 (docker: wlc-postgres)"
      docker run -d --name wlc-postgres `
        -e "POSTGRES_USER=$($env:PGUSER)" `
        -e "POSTGRES_PASSWORD=$($env:PGPASSWORD)" `
        -e "POSTGRES_DB=$($env:PGDATABASE)" `
        -p "$($env:PGPORT):5432" `
        postgres:16 | Out-Null
    }
    Write-Host "==> Esperando a que Postgres acepte conexiones..."
    1..30 | ForEach-Object {
      docker exec wlc-postgres pg_isready -U $env:PGUSER 2>$null | Out-Null
      if ($LASTEXITCODE -eq 0) { return }
      Start-Sleep -Seconds 1
    }
  } else {
    Write-Host "==> Postgres docker ya está corriendo (wlc-postgres)"
  }
} else {
  Write-Host "==> Docker omitido; se usa Postgres en $($env:PGHOST):$($env:PGPORT)"
}

Set-Location (Join-Path $Root "backend")

if (-not (Get-Command bundle -ErrorAction SilentlyContinue)) {
  Write-Error "No está 'bundle' en el PATH (instala Ruby + Bundler)."
}

Write-Host "==> bundle install"
bundle check 2>$null
if ($LASTEXITCODE -ne 0) { bundle install }

Write-Host "==> db:prepare (crea/migra)"
# En Windows, bin/rails y bin/dev no son ejecutables: hay que invocar Ruby/Foreman.
bundle exec rails db:prepare

Write-Host "==> Servidor en http://localhost:$($env:PORT)"
$foremanOk = $false
gem list foreman -i --silent 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) { $foremanOk = $true }
if (-not $foremanOk) {
  Write-Host "==> Instalando foreman..."
  gem install foreman
}
$env:RUBY_DEBUG_OPEN = "true"
$env:RUBY_DEBUG_LAZY = "true"
# Equivalente a backend/bin/dev (sin abrir el archivo 'dev' con el diálogo de Windows)
foreman start -f Procfile.dev
