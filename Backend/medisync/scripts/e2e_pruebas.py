#!/usr/bin/env python3
"""Pruebas end-to-end de RF-22, RF-24 y RF-30..RF-34 contra una app corriendo (BD de pruebas con
datos de scripts/seed_pruebas.sql y cuentas de scripts/seed_auth.sh).
Uso: python3 -I scripts/e2e_pruebas.py [http://localhost:8089]"""
import json, os, sys, urllib.request, urllib.error, urllib.parse

BASE = (sys.argv[1] if len(sys.argv) > 1 else "http://localhost:8089").rstrip("/")
PW = os.environ.get("QA_PASSWORD", "QaMedisync2026!")
fallos, total = [], 0

def http(metodo, ruta, token=None, cuerpo=None):
    h = {"Content-Type": "application/json"}
    if token: h["Authorization"] = "Bearer " + token
    req = urllib.request.Request(BASE + ruta, method=metodo, headers=h,
                                 data=json.dumps(cuerpo).encode() if cuerpo is not None else None)
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            raw = r.read(); return r.status, (json.loads(raw) if raw else None)
    except urllib.error.HTTPError as e:
        raw = e.read(); 
        try: return e.code, json.loads(raw)
        except Exception: return e.code, None

def check(desc, cond, extra=""):
    global total; total += 1
    print(("  ok   " if cond else "  FAIL ") + desc + ("" if cond else f"  -> {extra}"))
    if not cond: fallos.append(desc)

def login(email):
    s, b = http("POST", "/api/auth/login", cuerpo={"email": email, "password": PW})
    assert s == 200, f"login {email}: {s} {b}"
    return b["accessToken"]

print("== Login por rol")
T = {"admin": login("qa.admin@medisync.uy"), "func": login("qa.func@medisync.uy"),
     "med": login("qa.med1@medisync.uy"), "pac": login("qa.pac01@example.com")}
check("login con contraseña errónea rechazado", http("POST", "/api/auth/login",
      cuerpo={"email": "qa.admin@medisync.uy", "password": "mal"})[0] in (400, 401))

def matriz(desc, metodo, ruta, permitido, cuerpo=None, ok=200):
    for rol, tk in T.items():
        s, _ = http(metodo, ruta, tk, cuerpo)
        if rol == permitido: check(f"{desc}: {rol} permitido (HTTP {s})", s == ok, s)
        else: check(f"{desc}: {rol} prohibido", s == 403, s)
    check(f"{desc}: sin token 401", http(metodo, ruta)[0] == 401)

print("== Matriz de roles (solo lecturas / no destructivas)")
matriz("RF-30 GET /especialidades", "GET", "/api/especialidades", "admin")
matriz("RF-31 GET /consultorios", "GET", "/api/consultorios", "admin")
matriz("RF-32 GET /estadisticas", "GET", "/api/estadisticas/reservas-por-mes", "admin")
matriz("RF-33 GET /usuarios", "GET", "/api/usuarios", "admin")
matriz("RF-24 GET /turnos", "GET", "/api/turnos?consultorioId=1", "func")
matriz("RF-30 GET /especialidades sin filtros ni paginación", "GET", "/api/especialidades?size=5&page=0", "admin")
for rol in ("func", "med", "pac"):
    check(f"RF-34 DELETE por {rol} prohibido", http("DELETE", "/api/usuarios/1", T[rol])[0] == 403)
for rol in ("admin", "med", "pac"):
    check(f"RF-22 habilitar por {rol} prohibido", http("POST", "/api/turnos/1/habilitacion", T[rol], {})[0] == 403)
check("RF-34 DELETE sin token 401", http("DELETE", "/api/usuarios/1")[0] == 401)

print("== RF-30 especialidades")
s, b = http("GET", "/api/especialidades?nombre=qa&orden=ASC&size=20", T["admin"])
nombres = [e["nombre"] for e in b["contenido"]]
check("búsqueda parcial case-insensitive devuelve las 6 QA ordenadas ASC", s == 200 and nombres == sorted(nombres) and sum(n.startswith("QA ") for n in nombres) == 6, nombres)
s, b = http("GET", "/api/especialidades?nombre=QA&orden=DESC&size=20", T["admin"])
n2 = [e["nombre"] for e in b["contenido"]]
check("orden DESC", n2 == sorted(n2, reverse=True), n2)
s, b = http("GET", "/api/especialidades?nombre=QA&requierePase=true&size=20", T["admin"])
check("filtro requierePase=true -> Cardiología, Traumatología, Neurología",
      sorted(e["nombre"] for e in b["contenido"]) == ["QA Cardiología", "QA Neurología", "QA Traumatología"], b)
s, b = http("GET", "/api/especialidades?nombre=QA&requierePase=false&size=20", T["admin"])
check("filtro requierePase=false -> 3", b["totalElementos"] == 3 and all(not e["requierePase"] for e in b["contenido"]), b)
s, b = http("GET", "/api/especialidades?nombre=QA&size=2&page=1", T["admin"])
check("paginación size=2 page=1", len(b["contenido"]) == 2 and b["totalElementos"] == 6 and b["pagina"] == 1, b)
check("filtro sin resultados -> vacío", http("GET", "/api/especialidades?nombre=zzzz-no-existe", T["admin"])[1]["totalElementos"] == 0)
check("orden inválido -> 400", http("GET", "/api/especialidades?orden=XX", T["admin"])[0] == 400)

print("== RF-31 consultorios")
s, b = http("GET", "/api/consultorios?piso=3&orden=DESC&size=20", T["admin"])
nums = [c["numero"] for c in b["contenido"]]
qa3 = [n for n in nums if n in (301, 302, 303)]
check("piso=3 DESC contiene 303,302,301 en ese orden", qa3 == [303, 302, 301], nums)
s, b = http("GET", "/api/consultorios?numero=201", T["admin"])
c201 = [c for c in b["contenido"] if c["ubicacion"] and c["ubicacion"].startswith("QA")]
check("filtro por número=201", len(c201) == 1 and c201[0]["piso"] == 2, b)
cid201 = c201[0]["id"]
s, b = http("GET", f"/api/consultorios?consultorioId={cid201}", T["admin"])
check("filtro por id", b["totalElementos"] == 1 and b["contenido"][0]["numero"] == 201, b)
check("sort inválido no rompe (200)", http("GET", "/api/consultorios?sort=noExiste,asc", T["admin"])[0] == 200)
check("piso sin coincidencias -> vacío", http("GET", "/api/consultorios?piso=-7", T["admin"])[1]["totalElementos"] == 0)

print("== RF-32 estadísticas")
s, b = http("GET", "/api/estadisticas/reservas-por-mes?anio=2026", T["admin"])
check("12 meses", s == 200 and len(b) == 12, b)
total26 = sum(m["cantidadReservas"] for m in b)
check("hay reservas QA contadas (> 0) y todos los meses >= 0", total26 > 0 and all(m["cantidadReservas"] >= 0 for m in b), b)
check("meses ordenados 1..12", [m["mes"] for m in b] == list(range(1, 13)), [m["mes"] for m in b])
s, b0 = http("GET", "/api/estadisticas/reservas-por-mes", T["admin"])
check("sin año usa el actual", s == 200 and len(b0) == 12)
s, b = http("GET", "/api/estadisticas/reservas-por-mes?anio=2090", T["admin"])
check("año sin datos -> 12 meses en 0", s == 200 and all(m["cantidadReservas"] == 0 for m in b))
check("año inválido -> 400", http("GET", "/api/estadisticas/reservas-por-mes?anio=1900", T["admin"])[0] == 400)
check("año no numérico -> 400", http("GET", "/api/estadisticas/reservas-por-mes?anio=abc", T["admin"])[0] == 400)

print("== RF-33 usuarios")
def usuarios(q): return http("GET", "/api/usuarios?" + q, T["admin"])
s, b = usuarios("nombre=QA&size=100&orden=ASC")
ap = [u["apellido"] for u in b["contenido"]]
check("búsqueda por apellido 'QA' devuelve los 20 QA", s == 200 and b["totalElementos"] >= 20, b["totalElementos"])
check("orden ASC por apellido", ap == sorted(ap, key=str.lower) or ap == sorted(ap), ap[:5])
s, b = usuarios("nombre=QA&size=100&orden=DESC")
ap = [u["apellido"] for u in b["contenido"]]
check("orden DESC por apellido", ap == sorted(ap, reverse=True) or ap == sorted(ap, key=str.lower, reverse=True), ap[:5])
s, b = usuarios("nombre=QA&perfil=MEDICO&size=100")
check("filtro perfil=MEDICO -> 4 QA", sum(u["apellido"].startswith("QA") for u in b["contenido"]) == 4 and all(u["perfil"] == "MEDICO" for u in b["contenido"]), b)
s, b = usuarios("nombre=QA&genero=FEMENINO&perfil=PACIENTE&size=100")
check("género + perfil combinados", b["totalElementos"] > 0 and all(u["genero"] == "FEMENINO" and u["perfil"] == "PACIENTE" for u in b["contenido"]), b)
s, b = usuarios("cedula=91000001")
check("filtro por cédula exacta", b["totalElementos"] == 1 and b["contenido"][0]["email"] == "qa.pac01@example.com", b)
s, b = usuarios("nombre=QA&perfil=FUNCIONARIO&size=100")
estados = {u["email"]: u["estado"] for u in b["contenido"] if u["email"].startswith("qa.")}
check("estado ACTIVA / PENDIENTE_ACTIVACION según 'activo' (primer ingreso)",
      estados.get("qa.func@medisync.uy") == "ACTIVA" and estados.get("qa.func.pend@medisync.uy") == "PENDIENTE_ACTIVACION", estados)
check("sort inválido no rompe (200)", usuarios("sort=noExiste,asc")[0] == 200)
check("filtro sin resultados -> vacío", usuarios("nombre=zzzz-no-existe")[1]["totalElementos"] == 0)
check("género inválido -> 400", usuarios("genero=XX")[0] == 400)

print("== RF-24 turnos por consultorio")
s, b = http("GET", f"/api/turnos?consultorioId={cid201}", T["func"])
check("consultorio 201: 2 turnos (lunes y viernes)", s == 200 and b["totalElementos"] == 2 and all(t["consultorioId"] == cid201 for t in b["contenido"]), b)
check("sin consultorioId -> 400", http("GET", "/api/turnos", T["func"])[0] == 400)
check("consultorio inexistente -> vacío", http("GET", "/api/turnos?consultorioId=999999", T["func"])[1]["totalElementos"] == 0)
check("orden inválido -> 400", http("GET", f"/api/turnos?consultorioId={cid201}&orden=noExiste,asc", T["func"])[0] == 400)
check("orden desc por día válido", http("GET", f"/api/turnos?consultorioId={cid201}&orden=diaSemana,desc", T["func"])[0] == 200)

print("== RF-22 habilitar turnos suspendidos")
def turno_de(consultorio_numero, dia):
    s, b = http("GET", f"/api/consultorios?numero={consultorio_numero}", T["admin"])
    cid = [c for c in b["contenido"] if (c["ubicacion"] or "").startswith("QA")][0]["id"]
    s, b = http("GET", f"/api/turnos?consultorioId={cid}&size=50", T["func"])
    return [t for t in b["contenido"] if t["diaSemana"] == dia][0]
vie = turno_de(201, "VIERNES")
check("turno viernes c201 parte suspendido temporal", vie["estado"] == "SUSPENDIDO_TEMPORAL", vie)
s, b = http("POST", f"/api/turnos/{vie['id']}/habilitacion", T["func"], {})
check("habilitar sin cambios -> 200 HABILITADO conservando franja", s == 200 and b["estado"] == "HABILITADO" and b["diaSemana"] == "VIERNES" and b["horaInicio"].startswith("08:00"), b)
s, b = http("POST", f"/api/turnos/{vie['id']}/habilitacion", T["func"], {})
check("habilitar un turno ya habilitado -> 409", s == 409, (s, b))
check("turno inexistente -> 404", http("POST", "/api/turnos/999999/habilitacion", T["func"], {})[0] == 404)
ped = turno_de(202, "MARTES")  # med2 pediatría, suspendido temporal
check("turno martes c202 suspendido temporal", ped["estado"] == "SUSPENDIDO_TEMPORAL", ped)
s, b = http("POST", f"/api/turnos/{ped['id']}/habilitacion", T["func"], {"diaSemana": "MIERCOLES"})
check("cambio de día que se solapa con otro turno del consultorio -> 409", s == 409, (s, b))
s, b = http("POST", f"/api/turnos/{ped['id']}/habilitacion", T["func"], {"horaInicio": "17:00", "horaFin": "16:00"})
check("franja inválida (inicio >= fin) -> 400", s == 400, (s, b))
s, b = http("GET", f"/api/turnos?consultorioId={ped['consultorioId']}&size=50", T["func"])
check("tras los rechazos el turno sigue suspendido", [t for t in b["contenido"] if t["id"] == ped["id"]][0]["estado"] == "SUSPENDIDO_TEMPORAL")
s, b = http("POST", f"/api/turnos/{ped['id']}/habilitacion", T["func"], {"diaSemana": "JUEVES", "horaInicio": "15:00", "horaFin": "18:00"})
check("habilitar con nuevo día y franja -> 200", s == 200 and b["estado"] == "HABILITADO" and b["diaSemana"] == "JUEVES" and b["horaInicio"].startswith("15:00") and b["horaFin"].startswith("18:00"), (s, b))
derm = turno_de(301, "JUEVES")  # suspendido permanente
s, b = http("POST", f"/api/turnos/{derm['id']}/habilitacion", T["func"], {"diaSemana": "VIERNES"})
check("suspendido permanente se habilita cambiando de día -> 200", s == 200 and b["estado"] == "HABILITADO" and b["diaSemana"] == "VIERNES", (s, b))

print("== RF-34 baja física de usuarios")
def uid(cedula):
    s, b = usuarios(f"cedula={cedula}")
    return b["contenido"][0]["id"] if b["totalElementos"] else None
admin_id = uid("90000001")
check("autobaja -> 400", http("DELETE", f"/api/usuarios/{admin_id}", T["admin"])[0] == 400)
check("usuario inexistente -> 404", http("DELETE", "/api/usuarios/99999999", T["admin"])[0] == 404)
check("médico con reservas -> 409 y sigue existiendo", http("DELETE", f"/api/usuarios/{uid('90000023')}", T["admin"])[0] == 409 and uid("90000023") is not None)
check("funcionario con turnos -> 409 y sigue existiendo", http("DELETE", f"/api/usuarios/{uid('90000011')}", T["admin"])[0] == 409 and uid("90000011") is not None)
for desc, ced in [("paciente con historia (reservas, consultas, pase, notificaciones)", "91000010"),
                  ("paciente con cuenta de Auth", "91000011"), ("funcionario sin turnos", "90000012"),
                  ("administrador", "90000002"), ("médico sin reservas (con su turno)", "90000024")]:
    i = uid(ced)
    check(f"baja de {desc} -> 204", i is not None and http("DELETE", f"/api/usuarios/{i}", T["admin"])[0] == 204)
    check(f"  ya no aparece en el listado ({ced})", uid(ced) is None)
check("segunda baja del mismo usuario -> 404", http("DELETE", "/api/usuarios/%d" % i, T["admin"])[0] == 404)
check("la cuenta eliminada ya no puede iniciar sesión",
      http("POST", "/api/auth/login", cuerpo={"email": "qa.pac.baja.auth@example.com", "password": PW})[0] in (400, 401, 404))

print(f"\n{total - len(fallos)}/{total} verificaciones OK")
if fallos:
    print("FALLARON:"); [print(" -", f) for f in fallos]; sys.exit(1)
