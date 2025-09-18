param(
  [string]$Root = (Get-Location).Path,
  [string]$ToolsDir = "tools-sonar-noninvasivo\tools-sonar"
)

$ErrorActionPreference = "Stop"

function Get-Token {
  $tokenPath = Join-Path $Root "$ToolsDir\.sonar_token"
  if ($env:SONAR_TOKEN) { return $env:SONAR_TOKEN }
  if (Test-Path $tokenPath) {
    return (Get-Content $tokenPath -Raw).Trim()
  }
  Write-Host "No se encontró SONAR_TOKEN. Pega tu token (se guardará en $tokenPath para próximos usos):"
  $tok = Read-Host
  New-Item -ItemType Directory -Force -Path (Split-Path $tokenPath) | Out-Null
  Set-Content -Path $tokenPath -Value $tok -Encoding UTF8
  return $tok
}

$repos = Get-ChildItem -Path $Root -Directory | ForEach-Object {
  $sln = Get-ChildItem -Path $_.FullName -Filter *.sln -File -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($sln) { [PSCustomObject]@{ Name = $_.Name; Path = $_.FullName; Sln = $sln.Name } }
} | Sort-Object Name

if (-not $repos) {
  Write-Error "No se hallaron soluciones .sln en subcarpetas de $Root. Aborta."
}

Write-Host "`nRepos detectados:"
$idx = 1
$repos | ForEach-Object {
  Write-Host ("[{0}] {1}  (sln: {2})" -f $idx, $_.Name, $_.Sln)
  $idx++
}

$choice = Read-Host "Elige un número"
if (-not ($choice -as [int]) -or $choice -lt 1 -or $choice -gt $repos.Count) {
  Write-Error "Selección inválida."
}

$repo = $repos[[int]$choice - 1]
$token = Get-Token

$analyze = Join-Path $Root "$ToolsDir\scripts\analyze-local.ps1"
if (-not (Test-Path $analyze)) {
  Write-Error "No se encontró $analyze. Verifica la ruta ToolsDir ($ToolsDir)."
}

Write-Host "`n==> Analizando $($repo.Name) ..."
Push-Location $repo.Path
try {
  powershell -ExecutionPolicy Bypass -NoProfile -File $analyze -ProjectKey auto -SonarToken $token
} finally {
  Pop-Location
}
