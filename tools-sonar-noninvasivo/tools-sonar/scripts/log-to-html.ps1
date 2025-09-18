param([string]$Log = "build.log", [string]$Out = "report.html")
if (!(Test-Path $Log)) { Write-Error "No existe $Log"; exit 1 }
$raw = Get-Content $Log -Raw
$enc = [System.Web.HttpUtility]::HtmlEncode($raw)
$html = @"
<html>
  <head><meta charset='utf-8'><title>Informe de análisis</title></head>
  <body style=""font-family:Segoe UI, Roboto, Arial"">
    <h2>Informe de análisis local</h2>
    <p>Fuente: $Log</p>
    <pre>$enc</pre>
  </body>
</html>
"@
$html | Set-Content -Path $Out -Encoding UTF8
Write-Host "Generado $Out"
