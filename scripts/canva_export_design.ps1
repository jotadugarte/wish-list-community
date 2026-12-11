# Export a Canva design to PNG pages using a saved access token.
# Usage:
#   $env:CANVA_ACCESS_TOKEN = Get-Content -Raw "$env:USERPROFILE\.canva-amanee\access_token.txt"
#   .\scripts\canva_export_design.ps1 -DesignId "DAGxxxxx"

param(
  [Parameter(Mandatory = $true)]
  [string]$DesignId,
  [ValidateSet("png", "pdf", "jpg")]
  [string]$Format = "png"
)

$ErrorActionPreference = "Stop"
$Token = $env:CANVA_ACCESS_TOKEN
if ([string]::IsNullOrWhiteSpace($Token)) {
  $tokenFile = Join-Path $env:USERPROFILE ".canva-amanee\access_token.txt"
  if (Test-Path $tokenFile) {
    $Token = (Get-Content -Raw $tokenFile).Trim()
  }
}
if ([string]::IsNullOrWhiteSpace($Token)) {
  Write-Host "Missing access token. Run scripts\canva_oauth.ps1 first."
  exit 1
}

$OutDir = Join-Path $env:USERPROFILE ".canva-amanee\exports\$DesignId"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$headers = @{
  Authorization  = "Bearer $Token"
  "Content-Type" = "application/json"
}

$createBody = @{
  design_id = $DesignId
  format    = @{ type = $Format }
} | ConvertTo-Json -Depth 5

Write-Host "Starting export job ($Format) for $DesignId ..."
$job = Invoke-RestMethod -Method Post `
  -Uri "https://api.canva.com/rest/v1/exports" `
  -Headers $headers `
  -Body $createBody

$jobId = $job.job.id
if (-not $jobId) { $jobId = $job.id }
Write-Host "Job: $jobId"

$status = "in_progress"
$result = $null
for ($i = 0; $i -lt 40; $i++) {
  Start-Sleep -Seconds 2
  $result = Invoke-RestMethod -Method Get `
    -Uri "https://api.canva.com/rest/v1/exports/$jobId" `
    -Headers @{ Authorization = "Bearer $Token" }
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
  $ext = $Format
  $path = Join-Path $OutDir ("page_{0:D2}.{1}" -f $n, $ext)
  Invoke-WebRequest -Uri $url -OutFile $path
  Write-Host "Saved $path"
}

Write-Host "Done. Open: $OutDir"
