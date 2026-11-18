# API · Registrar consulta (CU 5.1) y Otorgar pase (CU 5.2)

Ambos endpoints son solo para el perfil **MEDICO**. Requieren `Authorization: Bearer <accessToken>`
(el token que devuelve `POST /api/auth/login`). Los errores usan el formato `application/problem+json`
(RFC 7807) con `type`, `title`, `status`, `detail` e `instance`; `detail` es un mensaje en español
apto para mostrar al usuario.

## POST /api/consultas — Registrar datos de consulta (RF-16)

**Request**

```json
{
  "cedulaPaciente": "10000004",
  "idReserva": 28,
  "motivoConsulta": "Dolor de pecho",
  "diagnostico": "Angina",
  "tratamientoIndicado": "Reposo",
  "instruccionesSeguimiento": "Control en 15 días",
  "otrosDatos": null
}
```

Obligatorios: todos menos `otrosDatos`. Cada texto admite hasta 5000 caracteres.

**201 Created**

```json
{
  "id": 3, "pacienteId": 4, "medicoId": 2, "especialidadId": 1, "fecha": "2026-10-22",
  "motivoConsulta": "Dolor de pecho", "diagnostico": "Angina", "tratamientoIndicado": "Reposo",
  "instruccionesSeguimiento": "Control en 15 días", "otrosDatos": null, "realizada": true
}
```

Al guardar, el paciente recibe una notificación (interfaz, correo y push).

Registrar la consulta también la deja marcada como realizada (RF-15): no hay un endpoint aparte
para marcarla, y `realizada` siempre vale `true`.

| Código | `type` (sufijo de `https://medisync.com/errors/`) | Cuándo | UI sugerida |
|---|---|---|---|
| 400 | `datos-invalidos` | Faltan campos, texto demasiado largo o la reserva es de otro paciente | Mostrar los campos a corregir |
| 400 | `http-message-not-readable` | JSON mal formado | — |
| 401 | `acceso-no-autorizado` / `token-*` | Sin token, token inválido, o la reserva es de un turno de otro médico | Reautenticar / mensaje |
| 403 | `acceso-prohibido` | El perfil del token no es médico | — |
| 404 | `paciente-inexistente` | La cédula no corresponde a un paciente ("CI no válida, permite corregir") | Permitir corregir la cédula |
| 404 | `reserva-inexistente` | La reserva no existe | — |
| 409 | `reserva-no-permitida` | La orden de la reserva no fue emitida en ventanilla o la fecha es futura | Mostrar `detail` |
| 409 | `consulta-ya-realizada` | La reserva ya tiene su consulta | Mostrar `detail` |

## GET /api/consultas/pendientes — Reservas para crear consulta (médico)

Reservas de los turnos del médico del token a las que todavía puede cargarle la consulta: estado `EMITIDO`,
fecha de hoy o anterior y sin consulta registrada (las mismas condiciones que valida `POST /api/consultas`).
Primero las más recientes. Sin parámetros ni paginación. Es la lista de la sección «Crear Consulta».

**200 OK**

```json
[
  {
    "reservaId": 73, "turnoId": 11, "fecha": "2026-11-02", "hora": "09:30:00", "numeroEnTurno": 4,
    "pacienteId": 42, "nombrePaciente": "Ana Pérez", "cedulaPaciente": "12345678",
    "especialidad": "Cardiología", "consultorio": "Consultorio 3", "urlFotoPaciente": null
  }
]
```

| Código | `type` | Cuándo | UI sugerida |
|---|---|---|---|
| 401 | `acceso-no-autorizado` / `token-*` | Sin token o médico inactivo | Reautenticar |
| 403 | `acceso-prohibido` | El perfil del token no es médico | — |

## POST /api/pases — Otorgar pase (RF-17)

**Request**

```json
{ "cedulaPaciente": "10000004", "especialidadId": 2, "fechaVencimiento": "2026-11-22" }
```

`fechaVencimiento` (formato `YYYY-MM-DD`): obligatoria, no puede ser anterior a hoy ni superar 365 días (RN-01).

**201 Created**

```json
{ "id": 3, "pacienteId": 4, "especialidadId": 2, "fechaVencimiento": "2026-11-22", "estado": "HABILITADO" }
```

Comportamiento a tener en cuenta:

- **Renovación:** si el paciente ya tiene un pase habilitado y vigente para esa especialidad, no se crea otro:
  se actualiza su vencimiento y se devuelve el mismo `id` (también con 201).
- **Requisito:** el paciente debe tener una consulta registrada con el médico que todavía no haya originado un
  pase (el pase queda anclado a esa consulta); si no, responde 404 `consulta-inexistente`.
- Al guardar, el paciente recibe una notificación (interfaz, correo y push).

| Código | `type` | Cuándo | UI sugerida |
|---|---|---|---|
| 400 | `vigencia-pase-invalida` | Fecha ausente, pasada o a más de 365 días | Mostrar `detail` |
| 400 | `datos-invalidos` | Falta cédula o especialidad, o la especialidad no existe | Mostrar los campos a corregir |
| 401 / 403 | ver arriba | Sin token / perfil distinto de médico | — |
| 404 | `paciente-inexistente` | Cédula sin paciente activo | Permitir corregir la cédula |
| 404 | `consulta-inexistente` | No hay consulta del paciente con el médico para anclar el pase | Mostrar `detail` |

## GET /api/pases — Mis pases (paciente)

Pases del paciente del token: para qué especialidad son, hasta cuándo valen y si hoy le sirven para reservar
(RN-02). Sin parámetros ni paginación.

**200 OK**

```json
[
  {
    "id": 3,
    "especialidad": { "id": 2, "nombre": "Cardiología", "descripcion": null, "requierePase": true },
    "fechaVencimiento": "2026-12-31",
    "estado": "HABILITADO",
    "vigente": true,
    "medico": "Ana Pérez"
  }
]
```

- `vigente`: `true` si hoy sirve para reservar (estado `HABILITADO` y `fechaVencimiento` hoy o posterior, fecha de
  Montevideo). Un pase `HABILITADO` con `vigente: false` está **vencido** (el estado `VENCIDO` no se guarda).
- `estado`: `HABILITADO`, `EN_USO` (lo usa una reserva activa; vuelve a `HABILITADO` si se cancela) o `CONSUMIDO`
  (se emitió la orden).
- `medico`: quien lo otorgó (el de la consulta que lo originó); `null` si no se puede resolver.
- Orden: vigentes (el que vence antes primero), en uso, vencidos y consumidos (del más reciente al más viejo).

| Código | `type` | Cuándo | UI sugerida |
|---|---|---|---|
| 401 | `acceso-no-autorizado` / `token-*` | Sin token o paciente inactivo | Reautenticar |
| 403 | `acceso-prohibido` | El perfil del token no es paciente | — |
