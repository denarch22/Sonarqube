@echo off
setlocal
set ROOT=%cd%
set TOOLS_DIR=tools-sonar-noninvasivo\tools-sonar
powershell -ExecutionPolicy Bypass -NoProfile -File "%TOOLS_DIR%\scripts\launcher.ps1" -Root "%ROOT%" -ToolsDir "%TOOLS_DIR%"
endlocal
