# Canva Connect OAuth (PKCE) — run locally on Windows.
# Never commit Client Secret or tokens. Do not paste secrets into chat.
#
# Usage (PowerShell, from repo root or any folder):
#   $env:CANVA_CLIENT_ID = "OC-...."
#   $env:CANVA_CLIENT_SECRET = "...."
#   .\scripts\canva_oauth.ps1
#
# Optional:
#   $env:CANVA_REDIRECT = "http://127.0.0.1:8787/oauth/canva/callback"
#   $env:CANVA_SCOPES = "design:content:read design:meta:read profile:read"

$ErrorActionPreference = "Stop"

$ClientId = $env:CANVA_CLIENT_ID
$ClientSecret = $env:CANVA_CLIENT_SECRET
$Redirect = if ($env:CANVA_REDIRECT) { $env:CANVA_REDIRECT } else { "http://127.0.0.1:8787/oauth/canva/callback" }
$Scopes = if ($env:CANVA_SCOPES) { $env:CANVA_SCOPES } else { "design:content:read design:meta:read profile:read" }
$OutDir = Join-Path $env:USERPROFILE ".canva-amanee"
$ListenPrefix = "http://127.0.0.1:8787/"

if ([string]::IsNullOrWhiteSpace($ClientId) -or [string]::IsNullOrWhiteSpace($ClientSecret)) {
  Write-Host "Set CANVA_CLIENT_ID and CANVA_CLIENT_SECRET in this PowerShell window first."
  Write-Host '  $env:CANVA_CLIENT_ID = "OC-...."'
  Write-Host '  $env:CANVA_CLIENT_SECRET = "...."'
  exit 1
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function New-Pkce {
  $chars = (48..57) + (65..90) + (97..122) + @(45, 46, 95, 126) # 0-9A-Za-z-._~
  $verifier = -join (1..64 | ForEach-Object { [char]($chars | Get-Random) })
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $hash = $sha.ComputeHash([Text.Encoding]::ASCII.GetBytes($verifier))
  } finally {
    $sha.Dispose()
  }
  $challenge = [Convert]::ToBase64String($hash).TrimEnd("=").Replace("+", "-").Replace("/", "_")
  return @{ Verifier = $verifier; Challenge = $challenge }
}

$pkce = New-Pkce
$pkce.Verifier | Set-Content -NoNewline (Join-Path $OutDir "verifier.txt")

$authUrl = "https://www.canva.com/api/oauth/authorize" +
  "?code_challenge=$($pkce.Challenge)" +
  "&code_challenge_method=S256" +
  "&response_type=code" +
  "&client_id=$([uri]::EscapeDataString($ClientId))" +
  "&redirect_uri=$([uri]::EscapeDataString($Redirect))" +
  "&scope=$([uri]::EscapeDataString($Scopes))"

Write-Host "Starting local callback listener on $ListenPrefix ..."
$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add($ListenPrefix)
try {
  $listener.Start()
} catch {
  Write-Host "Could not bind $ListenPrefix. Is another process using port 8787?"
  throw
}

Write-Host "Opening Canva authorize in your browser..."
Start-Process $authUrl
Write-Host "Accept the app in Canva. Waiting for redirect..."

$ctx = $listener.GetContext()
$query = $ctx.Request.Url.Query.TrimStart("?")
$code = $null
$errorParam = $null
foreach ($part in ($query -split "&")) {
  if ($part -like "code=*") { $code = [uri]::UnescapeDataString($part.Substring(5)) }
  if ($part -like "error=*") { $errorParam = [uri]::UnescapeDataString($part.Substring(6)) }
}

$html = "<html><body><p>OK — you can close this tab and return to PowerShell.</p></body></html>"
$bytes = [Text.Encoding]::UTF8.GetBytes($html)
$ctx.Response.ContentType = "text/html; charset=utf-8"
$ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
$ctx.Response.Close()
$listener.Stop()
$listener.Close()

if ($errorParam) {
  Write-Host "Canva returned error: $errorParam"
  exit 1
}
if ([string]::IsNullOrWhiteSpace($code)) {
  Write-Host "No authorization code in callback. Query was: $query"
  exit 1
}

$code | Set-Content -NoNewline (Join-Path $OutDir "code.txt")
Write-Host "Exchanging code for tokens..."

$pair = "${ClientId}:${ClientSecret}"
$basic = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))
$body = @{
  grant_type    = "authorization_code"
  code          = $code
  code_verifier = $pkce.Verifier
  redirect_uri  = $Redirect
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
  Write-Host "Token request failed."
  if ($_.ErrorDetails.Message) { Write-Host $_.ErrorDetails.Message }
  else { Write-Host $_.Exception.Message }
  Write-Host "Check Client ID/Secret in THIS window, and that Redirect URL matches Canva exactly."
  exit 1
}

$tokenPath = Join-Path $OutDir "tokens.json"
$tokenResponse | ConvertTo-Json -Depth 5 | Set-Content -Encoding utf8 $tokenPath
$tokenResponse.access_token | Set-Content -NoNewline (Join-Path $OutDir "access_token.txt")
if ($tokenResponse.refresh_token) {
  $tokenResponse.refresh_token | Set-Content -NoNewline (Join-Path $OutDir "refresh_token.txt")
}

Write-Host ""
Write-Host "Done. Tokens saved under: $OutDir"
Write-Host "  access_token.txt  (do not share)"
Write-Host "  tokens.json       (do not commit)"
Write-Host ""
Write-Host "Next (export a design to PNG) — after you have a design_id:"
Write-Host '  $env:CANVA_ACCESS_TOKEN = Get-Content -Raw "$env:USERPROFILE\.canva-amanee\access_token.txt"'
Write-Host "  Then run: .\scripts\canva_export_design.ps1 -DesignId YOUR_DESIGN_ID"
