#!/usr/bin/env bash
# Análisis estático de seguridad del APK con MobSF (Mobile Security Framework).
# Levanta MobSF en Docker, sube el APK, lo analiza y descarga los reportes.
set -euo pipefail

APK="$1"
CLAVE="ci-$(openssl rand -hex 16)"
mkdir -p reporte_mobsf

docker run -d --name mobsf -p 8000:8000 -e MOBSF_API_KEY="$CLAVE" \
  opensecurity/mobile-security-framework-mobsf:latest

echo "Esperando a MobSF..."
for i in $(seq 1 60); do
  if curl -sf http://localhost:8000/login/ >/dev/null 2>&1 || curl -sf http://localhost:8000/ >/dev/null 2>&1; then break; fi
  sleep 5
done

H="Authorization: $CLAVE"
HASH=$(curl -sf -H "$H" -F "file=@${APK}" http://localhost:8000/api/v1/upload | python3 -c 'import sys,json; print(json.load(sys.stdin)["hash"])')
echo "Hash del APK: $HASH"

curl -sf -H "$H" -d "hash=$HASH" http://localhost:8000/api/v1/scan > /dev/null
curl -sf -H "$H" -d "hash=$HASH" http://localhost:8000/api/v1/report_json -o reporte_mobsf/reporte_mobsf.json
curl -sf -H "$H" -d "hash=$HASH" http://localhost:8000/api/v1/scorecard -o reporte_mobsf/scorecard.json || true
curl -sf -H "$H" -d "hash=$HASH" http://localhost:8000/api/v1/download_pdf -o reporte_mobsf/reporte_mobsf.pdf || true

python3 - <<'PY'
import json, os
r = json.load(open("reporte_mobsf/reporte_mobsf.json"))
s = {}
try:
    s = json.load(open("reporte_mobsf/scorecard.json"))
except Exception:
    pass
lineas = ["# Análisis estático con MobSF", ""]
lineas.append(f"- App: {r.get('app_name')} {r.get('version_name')} ({r.get('package_name')})")
lineas.append(f"- SDK mínimo / objetivo: {r.get('min_sdk')} / {r.get('target_sdk')}")
if s:
    lineas.append(f"- Puntuación de seguridad: {s.get('security_score')}/100 · Calificación: {s.get('grade')}")
    for nivel in ("high", "warning", "info", "secure", "hotspot"):
        items = s.get(nivel) or []
        lineas.append(f"- {nivel}: {len(items)}")
        for it in items[:15]:
            lineas.append(f"  - {it.get('title')}")
perm = r.get("permissions") or {}
lineas.append(f"- Permisos declarados: {len(perm)}")
for k, v in perm.items():
    lineas.append(f"  - {k}: {v.get('status')}")
texto = "\n".join(lineas) + "\n"
print(texto)
open("reporte_mobsf/resumen.md", "w", encoding="utf-8").write(texto)
if os.environ.get("GITHUB_STEP_SUMMARY"):
    open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8").write(texto)
PY

docker logs mobsf > reporte_mobsf/mobsf.log 2>&1 || true
