# Arranca el backend local en Windows (Postgres nativo, sin Docker).
# Uso, desde la raíz del repo:
#   .\scripts\dev-local.ps1
#
# La clave vive en scripts/dev-local.env (ignorado por git).
# La primera vez el script te pide la clave y guarda el archivo.

$ErrorActionPreference = "Stop"

function Assert-LastExitOk {
  param([string]$Step)
  if ($null -ne $LASTEXITCODE -and $LASTEXITCODE -ne 0) {
    throw "Falló: $Step (exit $LASTEXITCODE)"
  }
}

function Import-DevLocalEnv {
  param([string]$Path)
  Get-Content $Path | ForEach-Object {
    $line = $_.Trim()
    if ($line -eq "" -or $line.StartsWith("#")) { return }
    $parts = $line.Split("=", 2)
    if ($parts.Count -ne 2) { return }
    $name = $parts[0].Trim()
    $value = $parts[1].Trim().Trim("'").Trim('"')
    Set-Item -Path "Env:$name" -Value $value
  }
}

function Ensure-DevLocalEnv {
  param([string]$EnvPath, [string]$ExamplePath)
  if (Test-Path $EnvPath) {
    Write-Host "==> Cargando $EnvPath"
    Import-DevLocalEnv -Path $EnvPath
    return
  }

  Write-Host "==> Primera vez: creando scripts/dev-local.env (solo en tu PC, no va a git)"
  $password = Read-Host "Clave de PostgreSQL (usuario postgres)"
  if ([string]::IsNullOrWhiteSpace($password)) {
    throw "Necesito la clave de Postgres para continuar."
  }

  $content = @"
PGHOST=127.0.0.1
PGPORT=5432
PGUSER=postgres
PGPASSWORD=$password
PGDATABASE=backend_development
PORT=3000
"@
  Set-Content -Path $EnvPath -Value $content -Encoding UTF8
  Import-DevLocalEnv -Path $EnvPath
  Write-Host "==> Guardado en scripts/dev-local.env (no va a git). Las próximas veces solo corre el script."
}

function Start-NativePostgresIfNeeded {
  # Intenta el servicio típico de PostgreSQL en Windows.
  $svc = Get-Service -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like "postgresql*" -or $_.DisplayName -like "PostgreSQL*" } |
    Select-Object -First 1
  if ($null -eq $svc) { return $false }
  if ($svc.Status -eq "Running") {
    Write-Host "==> Servicio Postgres ya corre: $($svc.Name)"
    return $true
  }
  Write-Host "==> Arrancando servicio Postgres: $($svc.Name)"
  try {
    Start-Service $svc.Name
    return $true
  } catch {
    Write-Host "==> No pude arrancar el servicio (¿PowerShell como Administrador?): $($_.Exception.Message)"
    return $false
  }
}

function Test-PostgresReady {
  param([string]$HostName, [int]$Port)
  try {
    $client = New-Object System.Net.Sockets.TcpClient
    $iar = $client.BeginConnect($HostName, $Port, $null, $null)
    $ok = $iar.AsyncWaitHandle.WaitOne(800)
    if ($ok -and $client.Connected) {
      $client.EndConnect($iar)
      $client.Close()
      return $true
    }
    $client.Close()
  } catch { }
  return $false
}

$Root = Resolve-Path (Join-Path $PSScriptRoot "..")
Set-Location $Root

$envFile = Join-Path $PSScriptRoot "dev-local.env"
$exampleFile = Join-Path $PSScriptRoot "dev-local.env.example"
Ensure-DevLocalEnv -EnvPath $envFile -ExamplePath $exampleFile

# 127.0.0.1 evita el bug de Windows localhost -> ::1
if (-not $env:PGHOST) { $env:PGHOST = "127.0.0.1" }
if (-not $env:PGPORT) { $env:PGPORT = "5432" }
if (-not $env:PGUSER) { $env:PGUSER = "postgres" }
if (-not $env:PGPASSWORD) { throw "Falta PGPASSWORD en scripts/dev-local.env" }
if (-not $env:PGDATABASE) { $env:PGDATABASE = "backend_development" }
if (-not $env:PORT) { $env:PORT = "3000" }
$env:DATABASE_URL = "postgres://$($env:PGUSER):$($env:PGPASSWORD)@$($env:PGHOST):$($env:PGPORT)/$($env:PGDATABASE)"

Write-Host "==> Repo: $Root"
Write-Host "==> DATABASE_URL: postgres://$($env:PGUSER):****@$($env:PGHOST):$($env:PGPORT)/$($env:PGDATABASE)"

if ($env:SKIP_PULL -ne "1") {
  Write-Host "==> git fetch + checkout main + pull"
  git fetch origin main
  Assert-LastExitOk "git fetch"
  git checkout main
  Assert-LastExitOk "git checkout main"
  git pull --ff-only origin main
  Assert-LastExitOk "git pull"
}

if (-not (Test-PostgresReady -HostName $env:PGHOST -Port ([int]$env:PGPORT))) {
  [void](Start-NativePostgresIfNeeded)
  Start-Sleep -Seconds 2
}

if (-not (Test-PostgresReady -HostName $env:PGHOST -Port ([int]$env:PGPORT))) {
  throw @"
Postgres no escucha en $($env:PGHOST):$($env:PGPORT).

Arranca PostgreSQL en Windows (servicios → postgresql-x64-… → Iniciar)
y vuelve a correr .\scripts\dev-local.ps1
"@
}

Write-Host "==> Postgres OK en $($env:PGHOST):$($env:PGPORT)"

Set-Location (Join-Path $Root "backend")

if (-not (Get-Command bundle -ErrorAction SilentlyContinue)) {
  throw "No está 'bundle' en el PATH (instala Ruby + Bundler)."
}

Write-Host "==> bundle install"
bundle check 2>$null
if ($LASTEXITCODE -ne 0) {
  bundle install
  Assert-LastExitOk "bundle install"
}

Write-Host "==> db:prepare (crea/migra)"
bundle exec rails db:prepare
Assert-LastExitOk "rails db:prepare"

Write-Host "==> Servidor en http://127.0.0.1:$($env:PORT)"
$env:RUBY_DEBUG_OPEN = "true"
$env:RUBY_DEBUG_LAZY = "true"

# Sin foreman: en Windows da ENOEXEC con bin/rails.
if ($env:SKIP_CSS -ne "1") {
  Write-Host "==> Tailwind watch en otra ventana"
  Start-Process -FilePath "powershell.exe" -ArgumentList @(
    "-NoExit",
    "-Command",
    "Set-Location '$PWD'; `$env:DATABASE_URL='$($env:DATABASE_URL)'; `$env:PGPASSWORD='$($env:PGPASSWORD)'; bundle exec rails tailwindcss:watch"
  ) | Out-Null
}

bundle exec rails server -b 127.0.0.1 -p $env:PORT
Assert-LastExitOk "rails server"
