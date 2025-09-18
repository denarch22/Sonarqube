#!/usr/bin/env bash
set -euo pipefail
LOG="${1:-build.log}"
OUT="${2:-report.html}"
if [[ ! -f "$LOG" ]]; then
  echo "No existe $LOG"; exit 1
fi
python3 - <<'PY'
import html,sys,os
log=sys.argv[1]; out=sys.argv[2]
with open(log,'r',encoding='utf-8',errors='ignore') as f:
    raw=f.read()
enc=html.escape(raw)
html_doc = "<html>\n<head><meta charset='utf-8'><title>Informe de análisis</title></head>\n" \
           "<body style=\"font-family:Segoe UI, Roboto, Arial\">\n" \
           "<h2>Informe de análisis local</h2>\n" \
           f"<p>Fuente: {os.path.basename(log)}</p>\n" \
           f"<pre>{enc}</pre>\n" \
           "</body></html>"
with open(out,'w',encoding='utf-8') as f:
    f.write(html_doc)
print(f"Generado {out}")
PY
