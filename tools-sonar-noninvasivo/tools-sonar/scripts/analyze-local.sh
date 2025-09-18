#!/usr/bin/env bash
set -euo pipefail

PROJECT_KEY="${1:-auto}"
SONAR_TOKEN="${SONAR_TOKEN:-}"
SONAR_URL="${2:-http://localhost:9000}"

if [[ -z "$SONAR_TOKEN" ]]; then
  echo "Falta token. Exporta SONAR_TOKEN o pásalo en línea: SONAR_TOKEN=xxx ./analyze-local.sh"
  exit 1
fi

SLN=$(find . -maxdepth 1 -name "*.sln" | head -n1 || true)
if [[ -z "$SLN" ]]; then
  echo "No se encontró .sln en la carpeta actual. Ubícate en la raíz del repo."
  exit 1
fi

if [[ "$PROJECT_KEY" == "auto" ]]; then
  PROJECT_KEY=$(basename "$PWD")
fi

if ! command -v dotnet >/dev/null 2>&1; then
  echo "Falta .NET SDK 8+"
  exit 1
fi
if ! command -v dotnet-sonarscanner >/dev/null 2>&1; then
  dotnet tool install --global dotnet-sonarscanner
  export PATH="$PATH:$HOME/.dotnet/tools"
fi

export SONAR_HOST_URL="$SONAR_URL"

rm -f build.log || true

echo "==> Sonar Begin ($PROJECT_KEY)"
dotnet-sonarscanner begin /k:"$PROJECT_KEY" /d:sonar.host.url="$SONAR_HOST_URL" /d:sonar.login="$SONAR_TOKEN" /d:sonar.cs.opencover.reportsPaths="**/coverage.opencover.xml"

echo "==> Restore"
dotnet restore 2>&1 | tee build.log

echo "==> Build"
dotnet build -c Release 2>&1 | tee -a build.log

echo "==> Test con cobertura (Coverlet/OpenCover)"
dotnet test -c Release /p:CollectCoverage=true /p:CoverletOutputFormat=opencover /p:CoverletOutput=./TestResults/coverage 2>&1 | tee -a build.log

echo "==> Sonar End"
dotnet-sonarscanner end /d:sonar.login="$SONAR_TOKEN"

echo "OK. Abre http://localhost:9000 para ver el proyecto '$PROJECT_KEY'."
