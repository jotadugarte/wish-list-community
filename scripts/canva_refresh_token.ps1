# Refresh a Canva Connect access token using env secrets (no browser).
# WLC-65 companion to canva_oauth.ps1 (interactive) and trello_canva_bridge.py (cloud).
#
# Required env:
#   CANVA_CLIENT_ID, CANVA_CLIENT_SECRET, CANVA_REFRESH_TOKEN
# Optional:
#   CANVA_TOKEN_DIR  (default: $HOME/.canva-amanee or %USERPROFILE%\.canva-amanee)
#
# Usage:
#   .\scripts\canva_refresh_token.ps1
#
# Canva may rotate refresh_token. This script writes the new value under CANVA_TOKEN_DIR
# and warns you to update the Cursor secret — never paste tokens into chat / git.

$ErrorActionPreference = "Stop"

$ClientId = $env:CANVA_CLIENT_ID
$ClientSecret = $env:CANVA_CLIENT_SECRET
$TokenDir = if ($env:CANVA_TOKEN_DIR) { $env:CANVA_TOKEN_DIR } else { Join-Path $HOME ".canva-amanee" }

$Refresh = $null
$refreshFile = Join-Path $TokenDir "refresh_token.txt"
if (Test-Path $refreshFile) {
  $Refresh = (Get-Content -Raw $refreshFile).Trim()
}
if ([string]::IsNullOrWhiteSpace($Refresh)) {
  $Refresh = $env:CANVA_REFRESH_TOKEN
}

if ([string]::IsNullOrWhiteSpace($ClientId) -or [string]::IsNullOrWhiteSpace($ClientSecret)) {
  Write-Host "Set CANVA_CLIENT_ID and CANVA_CLIENT_SECRET first."
  exit 1
}
if ([string]::IsNullOrWhiteSpace($Refresh)) {
  Write-Host "Set CANVA_REFRESH_TOKEN (or place refresh_token.txt under $TokenDir)."
  Write-Host "If the lineage was revoked, re-run .\scripts\canva_oauth.ps1 then update the Cursor secret."
  exit 1
}

New-Item -ItemType Directory -Force -Path $TokenDir | Out-Null

$pair = "${ClientId}:${ClientSecret}"
$basic = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))
$body = @{
  grant_type    = "refresh_token"
  refresh_token = $Refresh
}

try {
  $tokenResponse = Invoke-RestMethod -Method Post `
    -Uri "https://api.canva.com/rest/v1/oauth/token" `
    -Headers @{
      Authorization  = "Basic $basic"
      "Content-Type" = "application/x-www-form-urlencoded"
    } `
    -Body $body
} catch {
  Write-Host "Token refresh failed."
  if ($_.ErrorDetails.Message) { Write-Host $_.ErrorDetails.Message }
  else { Write-Host $_.Exception.Message }
  Write-Host "If you see invalid_grant / revoked, re-authorize with canva_oauth.ps1 and update CANVA_REFRESH_TOKEN."
  exit 1
}

$tokenResponse.access_token | Set-Content -NoNewline (Join-Path $TokenDir "access_token.txt")
if ($tokenResponse.refresh_token) {
  $tokenResponse.refresh_token | Set-Content -NoNewline $refreshFile
  Write-Host "WARN: Canva rotated refresh_token. Update Cursor secret CANVA_REFRESH_TOKEN from $refreshFile (do not paste into chat)."
}

$summary = [ordered]@{
  token_type = $tokenResponse.token_type
  expires_in = $tokenResponse.expires_in
  scope      = $tokenResponse.scope
  saved_at   = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
}
$summary | ConvertTo-Json | Set-Content -Encoding utf8 (Join-Path $TokenDir "tokens.json")

Write-Host "Refreshed. Access token: $(Join-Path $TokenDir 'access_token.txt')"
Write-Host "expires_in=$($tokenResponse.expires_in)"
