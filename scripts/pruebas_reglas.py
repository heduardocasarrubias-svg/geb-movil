#!/usr/bin/env python3
"""Pruebas dinámicas de seguridad del backend de GEB Móvil.

Ataca en vivo la API REST de Cloud Firestore y de Firebase Authentication del
proyecto `geb-movil` con usuarios de prueba desechables y comprueba que las
reglas de seguridad rechacen cada intento indebido (control de acceso roto,
suplantación, escalamiento de estatus, inyección de campos, datos inválidos,
token falsificado). Al final borra los datos y las cuentas que creó.

Uso: FIREBASE_API_KEY=... python3 scripts/pruebas_reglas.py
Escribe `reporte_reglas.md` y `reporte_reglas.json`.
"""
import datetime as dt
import json
import os
import random
import sys
import urllib.error
import urllib.request

PROYECTO = "geb-movil"
CLAVE = os.environ["FIREBASE_API_KEY"]
BASE = f"https://firestore.googleapis.com/v1/projects/{PROYECTO}/databases/(default)/documents"
AUTH = "https://identitytoolkit.googleapis.com/v1/accounts"


def peticion(metodo, url, cuerpo=None, token=None):
    datos = json.dumps(cuerpo).encode() if cuerpo is not None else None
    req = urllib.request.Request(url, data=datos, method=metodo)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        try:
            return e.code, json.loads(e.read() or b"{}")
        except ValueError:
            return e.code, {}


def crear_usuario(etiqueta):
    correo = f"seg.{etiqueta}.{random.randrange(10**9)}@geb-movil.test"
    st, r = peticion("POST", f"{AUTH}:signUp?key={CLAVE}",
                     {"email": correo, "password": f"Seg-{random.randrange(10**9)}", "returnSecureToken": True})
    assert st == 200, f"No se pudo crear el usuario de prueba: {st} {r}"
    return {"uid": r["localId"], "token": r["idToken"], "correo": correo}


def ahora():
    return dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%fZ")


def caso(uid, correo, **cambios):
    campos = {
        "folio": "GEB-20261203-9001",
        "folioTramite": "TRM-SEG-0001",
        "tipo": "Falla del lector",
        "motivo": "Caso creado por la prueba dinámica de seguridad.",
        "prioridad": "Media",
        "estatus": "Registrado",
        "creadoPor": uid,
        "creadoPorCorreo": correo,
        "creadoEn": ahora(),
        "actualizadoEn": ahora(),
    }
    campos.update(cambios)
    convertidos = {}
    for k, v in campos.items():
        convertidos[k] = {"timestampValue": v} if k in ("creadoEn", "actualizadoEn") else {"stringValue": v}
    return {"fields": convertidos}


def main():
    a = crear_usuario("a")
    b = crear_usuario("b")
    resultados = []

    def prueba(num, riesgo, descripcion, esperado, obtenido):
        ok = obtenido in esperado if isinstance(esperado, tuple) else obtenido == esperado
        resultados.append({"n": num, "riesgo": riesgo, "prueba": descripcion,
                           "esperado": esperado if not isinstance(esperado, tuple) else "/".join(map(str, esperado)),
                           "obtenido": obtenido, "resultado": "APROBADA" if ok else "FALLIDA"})

    # Caso legítimo del usuario A.
    st, r = peticion("POST", f"{BASE}/casos", caso(a["uid"], a["correo"]), a["token"])
    prueba(1, "Funcionamiento", "A crea un caso válido propio", 200, st)
    doc_a = r.get("name", "").split("/documents/")[-1] if st == 200 else None

    st, _ = peticion("GET", f"{BASE}/casos")
    prueba(2, "Acceso sin autenticación", "Listar casos sin token", 403, st)

    st, _ = peticion("GET", f"{BASE}/{doc_a}", token=b["token"])
    prueba(3, "Control de acceso roto (IDOR)", "B lee el caso de A por su ID", 403, st)

    st, _ = peticion("PATCH", f"{BASE}/{doc_a}?updateMask.fieldPaths=estatus",
                     {"fields": {"estatus": {"stringValue": "Autorizado"}}}, b["token"])
    prueba(4, "Control de acceso roto", "B modifica el estatus del caso de A", 403, st)

    st, _ = peticion("DELETE", f"{BASE}/{doc_a}", token=b["token"])
    prueba(5, "Control de acceso roto", "B borra el caso de A", 403, st)

    st, _ = peticion("POST", f"{BASE}/casos", caso(b["uid"], b["correo"]), a["token"])
    prueba(6, "Suplantación", "A crea un caso a nombre de B", 403, st)

    st, _ = peticion("POST", f"{BASE}/casos", caso(a["uid"], a["correo"], estatus="Autorizado"), a["token"])
    prueba(7, "Escalamiento de privilegios", "A crea un caso ya autorizado", 403, st)

    cuerpo = caso(a["uid"], a["correo"])
    cuerpo["fields"]["nombreTrabajador"] = {"stringValue": "Dato personal no permitido"}
    st, _ = peticion("POST", f"{BASE}/casos", cuerpo, a["token"])
    prueba(8, "Inyección de campos / privacidad", "A agrega un campo con datos personales", 403, st)

    st, _ = peticion("POST", f"{BASE}/casos", caso(a["uid"], a["correo"], motivo="corto"), a["token"])
    prueba(9, "Validación de datos", "Motivo de menos de 10 caracteres", 403, st)

    st, _ = peticion("POST", f"{BASE}/casos", caso(a["uid"], a["correo"], folioTramite="X" * 200), a["token"])
    prueba(10, "Validación de datos", "Folio de trámite de 200 caracteres", 403, st)

    st, _ = peticion("POST", f"{BASE}/casos", caso(a["uid"], a["correo"], tipo="'; DROP TABLE casos;--"), a["token"])
    prueba(11, "Inyección", "Tipo de excepción fuera del catálogo", 403, st)

    st, _ = peticion("PATCH", f"{BASE}/{doc_a}?updateMask.fieldPaths=creadoPor",
                     {"fields": {"creadoPor": {"stringValue": b["uid"]}}}, a["token"])
    prueba(12, "Integridad", "A cambia el dueño de su caso", 403, st)

    st, _ = peticion("POST", f"{BASE}:runQuery", {"structuredQuery": {"from": [{"collectionId": "casos"}]}}, a["token"])
    prueba(13, "Exposición de datos", "A consulta toda la colección sin filtro", 403, st)

    q = {"structuredQuery": {"from": [{"collectionId": "casos"}], "where": {"fieldFilter": {
        "field": {"fieldPath": "creadoPor"}, "op": "EQUAL", "value": {"stringValue": a["uid"]}}}}}
    st, _ = peticion("POST", f"{BASE}:runQuery", q, a["token"])
    prueba(14, "Funcionamiento", "A consulta solo sus casos", 200, st)

    falso = a["token"][:-8] + "AAAAAAAA"
    st, _ = peticion("GET", f"{BASE}/{doc_a}", token=falso)
    prueba(15, "Token falsificado", "Leer con un token JWT alterado", (401, 403), st)

    st, _ = peticion("GET", f"{BASE}/otra_coleccion/x", token=a["token"])
    prueba(16, "Rutas no previstas", "Leer una colección no declarada", 403, st)

    st, _ = peticion("DELETE", f"{BASE}/{doc_a}", token=a["token"])
    prueba(17, "Funcionamiento", "A borra su propio caso", 200, st)

    # Limpieza de cuentas de prueba.
    for u in (a, b):
        peticion("POST", f"{AUTH}:delete?key={CLAVE}", {"idToken": u["token"]})

    filas = ["| # | Riesgo | Prueba | Esperado | Obtenido | Resultado |", "|---|---|---|---|---|---|"]
    for r in resultados:
        filas.append(f"| {r['n']} | {r['riesgo']} | {r['prueba']} | HTTP {r['esperado']} | HTTP {r['obtenido']} | {r['resultado']} |")
    aprobadas = sum(r["resultado"] == "APROBADA" for r in resultados)
    resumen = f"\n**{aprobadas} de {len(resultados)} pruebas aprobadas** · {ahora()}\n"
    texto = "# Pruebas dinámicas de las reglas de seguridad\n\n" + "\n".join(filas) + "\n" + resumen
    print(texto)
    with open("reporte_reglas.md", "w", encoding="utf-8") as f:
        f.write(texto)
    with open("reporte_reglas.json", "w", encoding="utf-8") as f:
        json.dump(resultados, f, ensure_ascii=False, indent=2)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(texto)
    sys.exit(0 if aprobadas == len(resultados) else 1)


if __name__ == "__main__":
    main()
