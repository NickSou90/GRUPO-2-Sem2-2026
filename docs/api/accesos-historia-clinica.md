# API — Registro de accesos a la historia clínica

Cada vez que alguien que **no es el propio paciente** abre su historia clínica, sus enfermedades y alergias o el detalle de una consulta, el backend lo registra. También registra los **intentos denegados**, por ejemplo un médico que pide la historia de alguien que no es su paciente.

La historia clínica es reservada (Ley 18.335, art. 18). Este registro sirve para dos cosas:
- **investigar un acceso indebido**: quién vio qué y cuándo;
- **transparencia con el paciente**: puede ver quién consultó su historia.

Contexto legal: [`docs/cumplimiento-normativo.md`](../cumplimiento-normativo.md), puntos 3 y 7. Migración: `V19__accesos_historia_clinica.sql`.

## Qué se registra

| Ruta leída | Recurso | Cuándo cuenta como denegado |
|---|---|---|
| `GET /api/historia-clinica/pacientes/{id}` | `HISTORIA` | El paciente no reservó con ese médico (403) |
| `GET /api/historia-clinica/pacientes/{id}/antecedentes` | `ANTECEDENTES` | Ídem (403) |
| `GET /api/consultas/{id}` | `CONSULTA` | La consulta no existe o no le corresponde (404) |

- Cada pedido es un registro. Pasar de página en la historia también cuenta.
- **No se registran** las lecturas del paciente sobre su propia historia.
- Si guardar el registro falla, la lectura responde igual y el error queda en el log del backend.

## Listado para el administrador

`GET /api/historia-clinica/accesos` · solo **ADMINISTRADOR**

Parámetros opcionales:

| Parámetro | Tipo | Filtra por |
|---|---|---|
| `pacienteId` | número | Dueño de la historia |
| `pacienteCi` | texto (7 u 8 dígitos) | Dueño de la historia, por cédula. Si no está en el padrón (o no coincide con `pacienteId`) la respuesta viene vacía |
| `usuarioId` | número | Quién la leyó |
| `permitido` | `true` / `false` | Accesos concedidos o intentos denegados |
| `desde`, `hasta` | fecha ISO (`2026-12-01`) | Días inclusivos, en hora de Uruguay |
| `pagina`, `tamano` | número | Paginación (por defecto 0 y 20; máximo 100) |

Respuesta (lo más reciente primero):

```json
{
  "contenido": [
    {
      "id": 31,
      "fecha": "2026-12-04T10:15:02.123-03:00",
      "usuarioId": 731,
      "usuarioNombre": "Marta Suárez",
      "perfil": "MEDICO",
      "pacienteId": 42,
      "pacienteNombre": "Ana Pérez",
      "pacienteCi": "10000004",
      "recurso": "CONSULTA",
      "consultaId": 7,
      "permitido": true
    }
  ],
  "pagina": 0,
  "tamano": 20,
  "totalElementos": 1
}
```

- `usuarioNombre` o `pacienteNombre` vienen en `null` si ese usuario ya fue borrado. El id se conserva.
- `pacienteId` viene en `null` solo cuando se pidió una consulta que no existe.
- `consultaId` solo viene con `recurso = CONSULTA`.
- Errores: `400` si un id no es positivo, la cédula no tiene 7 u 8 dígitos o `desde` es posterior a `hasta`; `401` sin sesión; `403` con otro perfil.

## Listado para el paciente

`GET /api/historia-clinica/mia/accesos` · solo **PACIENTE**

Quién consultó la historia clínica del paciente autenticado. Devuelve **solo los accesos concedidos**: los intentos denegados no vieron nada y los revisa el administrador. Acepta `pagina` y `tamano`, y la respuesta tiene el mismo formato que el listado del administrador.

## En la app

- **Administrador:** *Registro de auditoría* → pestaña **Accesos a historias clínicas**. Filtra por cédula del paciente, resultado (permitidos o denegados) y fechas.
- **Paciente:** en *Historia clínica*, el botón **Quién vio mi historia clínica** abre la lista de quién la consultó.
