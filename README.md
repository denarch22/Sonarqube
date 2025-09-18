# SonarQube local (no invasivo) para .NET 8

Este instructivo te permite levantar un **SonarQube local** con PostgreSQL y analizar repos .NET **sin modificar tus archivos**.  
No publica comentarios en PRs y todo queda en tu máquina.

## Contenido del kit

- `tools-sonar-noninvasivo/`
  - `tools-sonar/infra/docker-compose.yml` → levanta SonarQube + Postgres (Postgres expuesto en **5439**, SonarQube en **9000**).
  - `tools-sonar/scripts/analyze-local.ps1` / `.sh` → análisis local con cobertura.
  - `tools-sonar/scripts/log-to-html.ps1` / `.sh` → convierte `build.log` a `report.html` (opcional).
  - `tools-sonar/README.md` → guía rápida.

- `tools-sonar-launcher-win/`
  - `run-sonar-local.bat` → **lanzador para Windows** que:
    - Detecta repos con `.sln` a 1 nivel.
    - Pide el **token** solo la primera vez y lo guarda en `tools-sonar\.sonar_token`.
    - Ejecuta el análisis con *ExecutionPolicy Bypass*.

## Estructura recomendada

Coloca ambas carpetas **al mismo nivel** que tus repos:

```
…\Documents\GitHub\
  biotablero-cm-backend\
  biotablero-search-backend\
  biotablero-frontend\
  tools-sonar-noninvasivo\
  tools-sonar-launcher-win\
```

> No copies nada dentro de tus repos. El kit funciona “desde afuera”.

---

## Requisitos

- **Docker** + **Docker Compose**
- **.NET SDK 8.0+**
- Windows PowerShell (para usar el launcher) o Bash (Linux/Mac)

---

## 1) Levantar SonarQube local

```bash
cd tools-sonar-noninvasivo/tools-sonar/infra
docker compose up -d
```

- UI: **http://localhost:9000** (usuario: `admin`, clave inicial: `admin` → cámbiala).
- PostgreSQL expuesto en **5439** (el contenedor usa 5432 internamente; no tienes que tocarlo).
- Para **detener**: `docker compose down`  
- Para **logs**: `docker compose logs -f`

---

## 2) Generar tu token (llave) en SonarQube

1. Abre **http://localhost:9000** y entra con tu usuario (por defecto, `admin`).
2. Arriba a la derecha → **My Account** → **Security**.
3. En **Generate Tokens**:  
   - Name: algo identificable (ej. `local-cm-backend`)  
   - Type: **User Token**  
   - Expires in: *No expiration* (recomendado en local)  
   - **Generate** y **copia** el valor (solo se muestra una vez).

> Ese valor es tu **SONAR_TOKEN**.

---

## 3) Analizar un repo .NET (Windows con launcher)

1. Asegúrate de tener levantado SonarQube (paso 1).
2. Doble clic a: `tools-sonar-launcher-win/run-sonar-local.bat`
3. El launcher listará las carpetas con `.sln`. Elige el **número** del repo (ej. `biotablero-cm-backend`).
4. **Primera vez**: pega el **SONAR_TOKEN** cuando lo pida.  
   - El token se guarda en `tools-sonar-noninvasivo/tools-sonar/.sonar_token` y no te lo vuelve a pedir.
5. Espera a que termine. Abre **http://localhost:9000** y verás el proyecto (Project Key = **nombre de la carpeta**).

> Si PowerShell te bloquea scripts: el launcher ya ejecuta con `-ExecutionPolicy Bypass`. No necesitas cambiar tu política global.

---

## 4) Analizar un repo .NET manualmente (sin launcher)

### Windows (PowerShell)
```powershell
# Ubícate en la raíz del repo (donde está el .sln)
cd biotablero-cm-backend

# Exporta el token en la sesión (o pásalo por parámetro)
$env:SONAR_TOKEN="sqp_xxx"

# Ejecuta el script del kit (ruta relativa hacia afuera)
powershell -ExecutionPolicy Bypass -File ..\tools-sonar-noninvasivo\tools-sonar\scripts\analyze-local.ps1 -ProjectKey auto
```

### Linux/Mac (Bash)
```bash
cd biotablero-cm-backend
export SONAR_TOKEN="sqp_xxx"
chmod +x ../tools-sonar-noninvasivo/tools-sonar/scripts/analyze-local.sh
../tools-sonar-noninvasivo/tools-sonar/scripts/analyze-local.sh auto
```

> Con `-ProjectKey auto` el script usa el **nombre de la carpeta** como clave del proyecto en SonarQube.

---

## 5) ¿Qué hace el análisis?

- **Compila** tu solución `.sln` (Release).
- **Ejecuta tests** con **Coverlet** (formato **OpenCover**) para cobertura (si tienes tests).
- Envía resultados al **SonarQube local**:
  - **Bugs**, **Vulnerabilidades**, **Code Smells** (mantenibilidad).
  - **Duplicación** de código.
  - **Cobertura** (si hay tests).
  - Métricas (complejidad, deuda técnica, etc.).

> No publica comentarios en PRs. Todo es **local** (UI SonarQube + `build.log` + opcional `report.html`).

---

## 6) Reporte HTML local (opcional)

Tras un análisis, puedes convertir el `build.log` a HTML:

### Windows
```powershell
..\tools-sonar-noninvasivo\tools-sonar\scripts\log-to-html.ps1 -Log build.log
```

### Linux/Mac
```bash
../tools-sonar-noninvasivo/tools-sonar/scripts/log-to-html.sh build.log
```

Genera `report.html` en la carpeta actual.

---

## 7) Tips y resolución de problemas

- **“No se encontró .sln…”**  
  Debes **ejecutar el análisis desde la raíz del repo** que tenga un `.sln`.  
  Verifica con: `Get-ChildItem *.sln` (PowerShell) o `ls *.sln` (Bash).

- **“Access is denied / PSSecurityException”**  
  Usa el launcher `.bat` (ya aplica `ExecutionPolicy Bypass`) o ejecuta:  
  `powershell -ExecutionPolicy Bypass -File <ruta-al-ps1>`

- **SonarQube no arranca**  
  - Verifica Docker corriendo.  
  - Reintenta: `docker compose down` y `docker compose up -d`.  
  - Asigna suficiente RAM a Docker (2–4 GB).

- **Sin cobertura**  
  El análisis funciona igual; solo verás 0%. Asegúrate de tener tests y que coverlet genere `coverage.opencover.xml` (los scripts ya lo hacen por defecto).

- **Cambiar/olvidar el token guardado**  
  El token está en `tools-sonar-noninvasivo/tools-sonar/.sonar_token`.  
  Bórralo o edítalo si necesitas actualizarlo.

---

## 8) Apagar y limpiar

```bash
cd tools-sonar-noninvasivo/tools-sonar/infra
docker compose down
```

Para borrar volúmenes (datos, logs):
```bash
docker compose down -v
```
*(Perderás la configuración y proyectos dentro de SonarQube.)*

---

## 9) Resumen rápido

1. Copia **tal cual** `tools-sonar-noninvasivo/` y `tools-sonar-launcher-win/` a la **carpeta padre** de tus repos.  
2. `docker compose up -d` en `tools-sonar-noninvasivo/tools-sonar/infra`.  
3. Genera tu **token** en http://localhost:9000.  
4. Doble clic a `tools-sonar-launcher-win/run-sonar-local.bat`, elige repo, pega token (una sola vez).  
5. Revisa resultados en SonarQube.
