# API · Pacientes del turno e historia clínica para el médico (RF-14)

El médico elige un turno y una fecha, ve los pacientes agendados y desde cada uno entra a su historia
clínica. Todas las rutas requieren `Authorization: Bearer <accessToken>`. Los errores usan
`application/problem+json` y `detail` es un mensaje en español apto para mostrar al usuario.

Para saber qué turnos ofrecer, usar `GET /api/turnos/mios` (RF-18).

## GET /api/turnos/{id}/pacientes?fecha=YYYY-MM-DD

Perfiles: **MEDICO** (solo sus turnos) y **FUNCIONARIO**. `fecha` es obligatoria.

Devuelve las reservas no canceladas (`RESERVADO` o `EMITIDO`) del turno en esa fecha, ordenadas por hora y
número. Si no hay ninguna, o la fecha no corresponde al día del turno, devuelve `[]`.

**200 OK**

```json
[
  {
    "reservaId": 73, "numeroEnTurno": 2, "nombrePaciente": "Ana Pérez", "cedulaPaciente": "45678901",
    "estado": "EMITIDO", "pacienteId": 42, "hora": "09:30:00",
    "urlFotoPaciente": "https://<proyecto>.supabase.co/storage/v1/object/sign/perfiles/...?token=..."
  }
]
```

`urlFotoPaciente` es una URL firmada de la foto de perfil que vence a los pocos minutos (300 s). Es
`null` si el paciente no tiene foto o si Storage no la pudo firmar; en ese caso se muestran sus
iniciales.

| Código | Cuándo |
|---|---|
| 400 | Falta `fecha` o no tiene formato `YYYY-MM-DD` |
| 401 | Sin token o token inválido |
| 403 | Perfil no permitido, o el turno es de otro médico |
| 404 | El turno no existe |

## GET /api/historia-clinica/pacientes/{pacienteId}

Perfil: **MEDICO**. Usar el `pacienteId` del listado anterior.

Devuelve la historia clínica completa del paciente, incluidas las consultas con otros médicos. El médico
solo puede verla si el paciente es suyo: hizo **alguna reserva no cancelada** en un turno de ese médico, de
cualquier fecha y emitida o no (los pacientes que el médico ve en «Mis turnos» y «Crear Consulta»). El
detalle de cada consulta (`GET /api/consultas/{id}`) sigue la misma regla.

Admite los mismos parámetros opcionales que `/api/historia-clinica/mia`: `especialidadId`, `desde`, `hasta`
(fechas inclusivas), `orden` (`asc` o `desc`; por defecto, las más recientes primero), `pagina` y `tamano`.

**200 OK**

```json
{
  "contenido": [
    { "id": 5, "fecha": "2026-10-04", "nombreMedico": "Luis Gómez",
      "especialidad": "Cardiología", "diagnostico": "Hipertensión leve" }
  ],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```

| Código | Cuándo |
|---|---|
| 400 | Parámetro inválido, o `desde` posterior a `hasta` |
| 401 | Sin token, token inválido o médico inactivo |
| 403 | Otro perfil, o el paciente no es de este médico (también si el paciente no existe) |

## GET /api/historia-clinica/pacientes/{pacienteId}/antecedentes

Perfil: **MEDICO**, con la misma regla de acceso que la historia clínica. Devuelve las enfermedades y
alergias del paciente, cada lista en orden alfabético. Se modifican solo al registrar una consulta (ver
`enfermedades` y `alergias` en `POST /api/consultas`).

**200 OK**

```json
{ "enfermedades": ["Asma", "Hipertensión"], "alergias": ["Penicilina"] }
```

| Código | Cuándo |
|---|---|
| 401 | Sin token, token inválido o médico inactivo |
| 403 | Otro perfil, o el paciente no es de este médico |

## GET /api/consultas/{id}

Perfiles: **PACIENTE** (sus consultas) y **MEDICO** (consultas de sus pacientes, con la misma regla de arriba).
Usar el `id` de cada renglón de la historia. La respuesta no cambia respecto de RF-13.

| Código | Cuándo |
|---|---|
| 401 | Sin token, token inválido o médico inactivo |
| 403 | Otro perfil |
| 404 | La consulta no existe o no le corresponde a la sesión (no se distingue) |
