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
  "otrosDatos": null,
  "pases": [
    { "especialidadId": 2, "mesesVigencia": 1 },
    { "especialidadId": 5, "mesesVigencia": 3 }
  ],
  "enfermedades": { "agregar": ["Hipertensión"], "quitar": [] },
  "alergias": { "agregar": [], "quitar": ["Penicilina"] }
}
```

Obligatorios: todos menos `otrosDatos`, `pases`, `enfermedades` y `alergias`. Cada texto admite hasta 5000 caracteres.

`enfermedades` y `alergias` (opcionales): cambios a esas listas del paciente, que se aplican en la misma
transacción que la consulta (si la consulta no se registra, no cambian). Agregar una que ya está o quitar una
que no está no hace nada; no se distinguen mayúsculas. Cada nombre: no vacío, hasta 200 caracteres; hasta 100
nombres por lista.

`pases` (opcional): pases que se otorgan junto con la consulta, en la misma transacción (si alguno es inválido
no se guarda nada). Cada especialidad debe requerir pase y no puede repetirse. `mesesVigencia` es obligatorio,
de 1 a 12 (RN-01): el pase vence hoy más esos meses (si ese día no existe en el mes, el último día del mes). Un
pase a la especialidad de la consulta es una **renovación**; a otra, una **derivación**. Si el paciente ya tiene
un pase habilitado y vigente para esa especialidad, se renueva ese (nuevo vencimiento) y queda anclado a esta consulta.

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
| 409 | `reserva-no-permitida` | La orden de la reserva no fue emitida en ventanilla o la reserva no es de hoy (la consulta se registra el mismo día) | Mostrar `detail` |
| 409 | `consulta-ya-realizada` | La reserva ya tiene su consulta | Mostrar `detail` |
| 400 | `datos-invalidos` | Algún pase sin especialidad, inexistente, que no requiere pase o repetida | Mostrar `detail` |
| 400 | `vigencia-pase-invalida` | Algún pase sin `mesesVigencia` o fuera de 1 a 12 | Mostrar `detail` |

## GET /api/consultas/pendientes — Reservas para crear consulta (médico)

Reservas de los turnos del médico del token a las que todavía puede cargarle la consulta: estado `EMITIDO`,
fecha **de hoy** (la consulta se registra el mismo día de la reserva) y sin consulta registrada (las mismas
condiciones que valida `POST /api/consultas`). Ordenadas por hora y número.
Primero las más recientes. Sin parámetros ni paginación. Es la lista de la sección «Crear Consulta».

**200 OK**

```json
[
  {
    "reservaId": 73, "turnoId": 11, "fecha": "2026-11-02", "hora": "09:30:00", "numeroEnTurno": 4,
    "pacienteId": 42, "nombrePaciente": "Ana Pérez", "cedulaPaciente": "12345678",
    "especialidadId": 2, "especialidad": "Cardiología", "consultorio": "Consultorio 3", "urlFotoPaciente": null
  }
]
```

| Código | `type` | Cuándo | UI sugerida |
|---|---|---|---|
| 401 | `acceso-no-autorizado` / `token-*` | Sin token o médico inactivo | Reautenticar |
| 403 | `acceso-prohibido` | El perfil del token no es médico | — |

## GET /api/consultas/realizadas — Consultas realizadas por el médico (sección «Otorgar pase»)

Consultas que registró el médico del token, de la más reciente a la más vieja (fecha y hora de la reserva).
Traen los datos clínicos (para mostrarlos sin otra llamada) y cuántos pases originaron.

| Parámetro | Descripción |
|---|---|
| `paciente` | Opcional. Nombre (contiene, sin distinguir mayúsculas) o cédula (sus dígitos, completa o en parte) |
| `fecha` | Opcional (`YYYY-MM-DD`). Solo las consultas de ese día |
| `pagina`, `tamano` | Paginación (por defecto 0 y 20) |

**200 OK**

```json
{
  "contenido": [
    {
      "consultaId": 3, "reservaId": 28, "fecha": "2026-11-02", "hora": "09:30:00",
      "pacienteId": 42, "nombrePaciente": "Ana Pérez", "cedulaPaciente": "12345678",
      "especialidadId": 2, "especialidad": "Cardiología", "urlFotoPaciente": null,
      "motivoConsulta": "Dolor de pecho", "diagnostico": "Angina", "tratamientoIndicado": "Reposo",
      "instruccionesSeguimiento": "Control en 15 días", "otrosDatos": null, "cantidadPases": 1, "admitePases": true
    }
  ],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```

## GET /api/consultas/{id}/pases — Pases de una consulta (médico)

Pases que originó una consulta del médico del token, en el orden en que se otorgaron.

**200 OK**

```json
[
  {
    "id": 3,
    "especialidad": { "id": 2, "nombre": "Cardiología", "descripcion": null, "requierePase": true },
    "fechaVencimiento": "2026-12-22", "estado": "HABILITADO", "tipo": "RENOVACION"
  }
]
```

`tipo`: `RENOVACION` si es para la especialidad de la consulta; `DERIVACION` si es para otra.

## POST /api/consultas/{id}/pases — Agregar pases a una consulta realizada (médico)

Agrega pases a una consulta ya registrada por el médico del token. **No modifica los datos clínicos.** Mismas
reglas que `pases` en `POST /api/consultas`. Responde **201** con todos los pases de la consulta (mismo formato
que el GET).

```json
{ "pases": [ { "especialidadId": 5, "mesesVigencia": 3 } ] }
```

Errores de los dos endpoints de pases de una consulta:

| Código | `type` | Cuándo | UI sugerida |
|---|---|---|---|
| 400 | `datos-invalidos` | Sin pases, o alguno sin especialidad, inexistente, que no requiere pase o repetida | Mostrar `detail` |
| 400 | `vigencia-pase-invalida` | `mesesVigencia` ausente o fuera de 1 a 12 | Mostrar `detail` |
| 401 / 403 | ver arriba | Sin token / perfil distinto de médico | — |
| 404 | `consulta-inexistente` | La consulta no existe o la registró otro médico | Volver al listado |
| 409 | `pase-fuera-de-plazo` | La consulta es de hace más de 7 días | Mostrar `detail` |

**Plazo:** solo se otorgan pases hasta **7 días después de la consulta** (fecha de la reserva). Aplica a
`POST /api/consultas` con `pases`, a `POST /api/consultas/{id}/pases` y a `POST /api/pases`. En el listado de
consultas realizadas, `admitePases` indica si la consulta todavía está dentro del plazo.
| 404 | `paciente-inexistente` | El paciente de la consulta ya no está activo | Mostrar `detail` |

## POST /api/pases — Otorgar pase (RF-17)

> La interfaz web ya no lo usa: los pases se agregan a una consulta concreta (`POST /api/consultas` con `pases`
> o `POST /api/consultas/{id}/pases`). Se mantiene por compatibilidad.

**Request**

```json
{ "cedulaPaciente": "10000004", "especialidadId": 2, "mesesVigencia": 1 }
```

`mesesVigencia`: obligatorio, de 1 a 12 (RN-01). El pase vence hoy más esos meses; la respuesta trae la fecha
calculada en `fechaVencimiento`.

**201 Created**

```json
{ "id": 3, "pacienteId": 4, "especialidadId": 2, "fechaVencimiento": "2026-11-22", "estado": "HABILITADO" }
```

Comportamiento a tener en cuenta:

- **Renovación:** si el paciente ya tiene un pase habilitado y vigente para esa especialidad, no se crea otro:
  se actualiza su vencimiento y se devuelve el mismo `id` (también con 201).
- **Requisito:** el paciente debe tener una consulta registrada con el médico que todavía no haya originado
  ningún pase (el pase queda anclado a esa consulta); si no, responde 404 `consulta-inexistente`. Desde V10 una
  consulta puede tener varios pases, pero este endpoint sigue eligiendo una consulta sin pases.
- Al guardar, el paciente recibe una notificación (interfaz, correo y push).

| Código | `type` | Cuándo | UI sugerida |
|---|---|---|---|
| 400 | `vigencia-pase-invalida` | `mesesVigencia` ausente o fuera de 1 a 12 | Mostrar `detail` |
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
