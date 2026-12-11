# Trello -> Canva export (Windows). Prefers the shared Python bridge.
# Owner intent: Backlog cards on "Estatus Amanee App" with a Canva link are
# design work — export all pages and keep order/labels.
#
# Env: CANVA_* + TRELLO_API_KEY + TRELLO_TOKEN (see trello_canva_bridge.py header)
#
# Usage:
#   .\scripts\trello_canva_export.ps1 -WatchBacklog
#   .\scripts\trello_canva_export.ps1 -WatchBacklog -Export
#   .\scripts\trello_canva_export.ps1 -Card "https://trello.com/c/1qjjQnlC/..."
#   .\scripts\trello_canva_export.ps1 -Card "1qjjQnlC" -DryParse

param(
  [string]$Card = "",
  [switch]$WatchBacklog,
  [switch]$Export,
  [switch]$DryParse,
  [switch]$Json,
  [ValidateSet("png", "pdf", "jpg")]
  [string]$Format = "png",
  [string]$DesignId = "",
  [string[]]$PageLabel = @()
)

$ErrorActionPreference = "Stop"
$pyBridge = Join-Path $PSScriptRoot "trello_canva_bridge.py"
if (-not (Test-Path $pyBridge)) {
  Write-Host "Missing $pyBridge"
  exit 1
}

if (Get-Command python3 -ErrorAction SilentlyContinue) { $py = "python3" }
elseif (Get-Command python -ErrorAction SilentlyContinue) { $py = "python" }
else {
  Write-Host "python3/python required (shared bridge). On cloud agents use ./scripts/trello_canva_bridge.sh"
  exit 1
}

if ($WatchBacklog) {
  $argv = @($pyBridge, "watch-backlog", "--format", $Format)
  if ($Export) { $argv += "--export" }
  if ($Json) { $argv += "--json" }
  & $py @argv
  exit $LASTEXITCODE
}

if ([string]::IsNullOrWhiteSpace($Card)) {
  Write-Host "Provide -Card <id|url|shortLink> or -WatchBacklog."
  exit 1
}

$argv = @($pyBridge, "from-trello", "--card", $Card, "--format", $Format)
if ($DesignId) { $argv += @("--design-id", $DesignId) }
if ($DryParse) { $argv += "--dry-parse" }
foreach ($label in $PageLabel) { $argv += @("--page-label", $label) }
& $py @argv
exit $LASTEXITCODE
