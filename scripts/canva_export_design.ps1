# Export all pages of a Canva design (PNG/PDF/JPG) via Connect REST.
# Prefers cloud-agent path: python scripts/trello_canva_bridge.py export ...
# This script is the Windows-native twin (uses env secrets + optional refresh).
#
# Required: CANVA_ACCESS_TOKEN, OR (CANVA_CLIENT_ID + CANVA_CLIENT_SECRET + CANVA_REFRESH_TOKEN)
# Optional: CANVA_EXPORT_ROOT, CANVA_TOKEN_DIR, -PageLabel "1=Dashboard"
#
# Usage:
#   .\scripts\canva_export_design.ps1 -DesignId "DAHc5ksKnoE"
#   .\scripts\canva_export_design.ps1 -DesignId "DAHc5ksKnoE" -PageLabel "1=Dashboard","2=Login"
#
# Output default (when project store media/ exists):
#   /cursor/stores/.../media/canva-exports/<design_id>/page_NN[_Label].png + manifest.json
# Else: %USERPROFILE%\.canva-amanee\exports\<design_id>\

param(
  [Parameter(Mandatory = $true)]
  [string]$DesignId,
  [ValidateSet("png", "pdf", "jpg")]
  [string]$Format = "png",
  [string]$OutDir = "",
  [string[]]$PageLabel = @()
)

$ErrorActionPreference = "Stop"

# Prefer the shared Python bridge when available (keeps page labels/manifest in sync).
$repoRoot = Split-Path -Parent $PSScriptRoot
$pyBridge = Join-Path $PSScriptRoot "trello_canva_bridge.py"
if (Get-Command python3 -ErrorAction SilentlyContinue) {
  $py = "python3"
} elseif (Get-Command python -ErrorAction SilentlyContinue) {
  $py = "python"
} else {
  $py = $null
}

if ($py -and (Test-Path $pyBridge)) {
  $argv = @($pyBridge, "export", "--design-id", $DesignId, "--format", $Format)
  if ($OutDir) { $argv += @("--out-dir", $OutDir) }
  foreach ($label in $PageLabel) { $argv += @("--page-label", $label) }
  & $py @argv
  exit $LASTEXITCODE
}

# Fallback: pure PowerShell (no page-label filenames / manifest).
$TokenDir = if ($env:CANVA_TOKEN_DIR) { $env:CANVA_TOKEN_DIR } else { Join-Path $HOME ".canva-amanee" }
$Token = $env:CANVA_ACCESS_TOKEN
if ([string]::IsNullOrWhiteSpace($Token) -and (Test-Path (Join-Path $TokenDir "access_token.txt"))) {
  $Token = (Get-Content -Raw (Join-Path $TokenDir "access_token.txt")).Trim()
}
if ([string]::IsNullOrWhiteSpace($Token)) {
  Write-Host "No access token; run .\scripts\canva_refresh_token.ps1 first."
  exit 1
}

$ExportRoot = if ($env:CANVA_EXPORT_ROOT) {
  $env:CANVA_EXPORT_ROOT
} elseif (Test-Path "/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/media") {
  "/cursor/stores/bc-32a5179f-cc50-4940-94d7-70abc32641c4/media/canva-exports"
} else {
  Join-Path $TokenDir "exports"
}

if ([string]::IsNullOrWhiteSpace($OutDir)) {
  $OutDir = Join-Path $ExportRoot $DesignId
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$headers = @{
  Authorization  = "Bearer $Token"
  "Content-Type" = "application/json"
}
$createBody = @{ design_id = $DesignId; format = @{ type = $Format } } | ConvertTo-Json -Depth 5
Write-Host "Starting export job ($Format) for $DesignId (all pages) ..."
$job = Invoke-RestMethod -Method Post -Uri "https://api.canva.com/rest/v1/exports" -Headers $headers -Body $createBody
$jobId = $job.job.id
if (-not $jobId) { $jobId = $job.id }

$result = $null
$status = "in_progress"
for ($i = 0; $i -lt 40; $i++) {
  Start-Sleep -Seconds 2
  $result = Invoke-RestMethod -Method Get -Uri "https://api.canva.com/rest/v1/exports/$jobId" -Headers @{ Authorization = "Bearer $Token" }
  $status = $result.job.status
  if (-not $status) { $status = $result.status }
  Write-Host "  status: $status"
  if ($status -eq "success" -or $status -eq "failed") { break }
}

if ($status -ne "success") {
  Write-Host "Export failed or timed out."
  $result | ConvertTo-Json -Depth 8 | Write-Host
  exit 1
}

$urls = $result.job.urls
if (-not $urls) { $urls = $result.urls }
$n = 0
foreach ($url in $urls) {
  $n++
  $path = Join-Path $OutDir ("page_{0:D2}.{1}" -f $n, $Format)
  Invoke-WebRequest -Uri $url -OutFile $path
  Write-Host "Saved $path"
}
Write-Host "Done. Open: $OutDir"
