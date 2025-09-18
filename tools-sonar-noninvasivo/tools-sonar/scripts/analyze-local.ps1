param(
  [string]$ProjectKey = "auto",
  [string]$SonarToken = $env:SONAR_TOKEN,
  [string]$SonarUrl = "http://localhost:9000"
)

$ErrorActionPreference = "Stop"

if (-not $SonarToken) { Write-Error "Falta token. Exporta SONAR_TOKEN o pásalo como -SonarToken."; exit 1 }

# Detectar .sln
$solution = Get-ChildItem -Filter *.sln -Recurse -Depth 1 | Select-Object -First 1
if (-not $solution) { Write-Error "No se encontró .sln en la carpeta actual. Ubícate en la raíz del repo."; exit 1 }

# ProjectKey automático = nombre de carpeta
if ($ProjectKey -eq "auto") {
  $ProjectKey = Split-Path -Leaf (Get-Location)
}

if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) { Write-Error "Falta .NET SDK 8+" }
if (-not (Get-Command dotnet-sonarscanner -ErrorAction SilentlyContinue)) {
  Write-Host "Instalando dotnet-sonarscanner (global)..."
  dotnet tool install --global dotnet-sonarscanner | Out-Null
}

$env:SONAR_HOST_URL = $SonarUrl
$env:SONAR_TOKEN    = $SonarToken

if (Test-Path build.log) { Remove-Item build.log -Force }

Write-Host "==> Sonar Begin ($ProjectKey)"
dotnet-sonarscanner begin /k:"$ProjectKey" /d:sonar.host.url="$env:SONAR_HOST_URL" /d:sonar.login="$env:SONAR_TOKEN" /d:sonar.cs.opencover.reportsPaths="**/coverage.opencover.xml"

Write-Host "==> Restore"
dotnet restore 2>&1 | Tee-Object -FilePath build.log

Write-Host "==> Build"
dotnet build -c Release 2>&1 | Tee-Object -FilePath build.log -Append

Write-Host "==> Test con cobertura (Coverlet/OpenCover)"
dotnet test -c Release /p:CollectCoverage=true /p:CoverletOutputFormat=opencover /p:CoverletOutput=./TestResults/coverage 2>&1 | Tee-Object -FilePath build.log -Append

Write-Host "==> Sonar End"
dotnet-sonarscanner end /d:sonar.login="$env:SONAR_TOKEN"

Write-Host "OK. Abre http://localhost:9000 para ver el proyecto '$ProjectKey'."
