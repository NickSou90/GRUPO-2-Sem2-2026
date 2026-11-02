#!/usr/bin/env python3
"""Crea (o reutiliza) las cuentas de Supabase Auth de los usuarios QA que inician sesión y
emite el SQL que las vincula (usuario.auth_id). Lee .env; usa SUPABASE_SECRET_KEY (solo servidor).
Uso: python3 -I scripts/seed_auth.py | docker psql ...  (lo orquesta seed_auth.sh)"""
import json, os, sys, urllib.request, urllib.error

PASSWORD = os.environ.get("QA_PASSWORD", "QaMedisync2026!")
CUENTAS = ["qa.admin@medisync.uy", "qa.func@medisync.uy", "qa.med1@medisync.uy",
           "qa.pac01@example.com", "qa.pac.baja.auth@example.com"]

env = {}
for linea in open(os.path.join(os.path.dirname(__file__), "..", ".env")):
    if "=" in linea and not linea.startswith("#"):
        k, v = linea.rstrip("\n").split("=", 1)
        env[k] = v
base, clave = env["SUPABASE_URL"].rstrip("/"), env["SUPABASE_SECRET_KEY"]
H = {"apikey": clave, "Authorization": "Bearer " + clave, "Content-Type": "application/json"}

def llamar(metodo, ruta, cuerpo=None):
    req = urllib.request.Request(base + ruta, method=metodo, headers=H,
                                 data=json.dumps(cuerpo).encode() if cuerpo is not None else None)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")

existentes = {}
estado, cuerpo = llamar("GET", "/auth/v1/admin/users?per_page=1000")
for u in cuerpo.get("users", []):
    existentes[u["email"].lower()] = u["id"]

print("begin;")
for email in CUENTAS:
    uid = existentes.get(email)
    if uid:  # reutiliza y fija la contraseña conocida
        llamar("PUT", f"/auth/v1/admin/users/{uid}", {"password": PASSWORD, "email_confirm": True})
    else:
        estado, c = llamar("POST", "/auth/v1/admin/users",
                           {"email": email, "password": PASSWORD, "email_confirm": True})
        if estado >= 300:
            sys.exit(f"No se pudo crear {email}: HTTP {estado} {c.get('msg') or c.get('error_description')}")
        uid = c["id"]
    print(f"update public.usuario set auth_id = '{uid}' where email = '{email}';", file=sys.stdout)
    print(f"{email}: ok", file=sys.stderr)
print("commit;")
