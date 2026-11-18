# API · Listados del médico (RF-18)

Requieren `Authorization: Bearer <accessToken>`. Los errores usan `application/problem+json`.

## GET /api/turnos/mios

Perfil: **MEDICO**. Devuelve los turnos del médico autenticado con su cantidad de reservas no canceladas.

| Parámetro | Descripción |
|---|---|
| `minimoReservas`, `maximoReservas` | Opcionales. Filtran por cantidad de reservas; los dos límites son inclusivos. |
| `fecha` | Opcional, `YYYY-MM-DD`. Con fecha, el filtro y `cantidadReservas` miran solo ese día. Sin fecha, cuentan todas las fechas. `horasDisponibles` usa esta fecha o, si falta, la próxima ocurrencia del turno. |
| `pagina`, `tamano`, `orden` | Paginación. `orden` es `campo,asc` o `campo,desc`, con campo `id`, `diaSemana`, `horaInicio`, `horaFin`, `capacidadMaxima` o `estado`. |

**200 OK**

```json
{
  "contenido": [
    {
      "id": 51, "diaSemana": "LUNES", "horaInicio": "09:00:00", "horaFin": "12:00:00",
      "medicoId": 17, "especialidadId": 4, "consultorioId": 2, "capacidadMaxima": 6,
      "estado": "HABILITADO", "horasDisponibles": ["09:00:00", "09:30:00"], "cantidadReservas": 3
    }
  ],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```

| Código | Cuándo |
|---|---|
| 400 | Rango inválido (negativos o mínimo mayor que máximo), fecha mal escrita, o paginación u orden no permitidos |
| 401 | Sin token o token inválido |
| 403 | El perfil no es médico |

## GET /api/especialidades

Cualquier perfil autenticado. Cada especialidad indica en `requierePase` si necesita pase previo.

| Parámetro | Descripción |
|---|---|
| `nombre` | Opcional. Busca por parte del nombre, sin distinguir mayúsculas ni tildes ("velez" encuentra "Vélez"). |
| `requierePase` | Opcional, `true` o `false`. |
| `orden` | Opcional, `ASC` o `DESC`, por nombre. |
| `page`, `size` | Paginación. |

**200 OK**

```json
{
  "contenido": [
    { "id": 2, "nombre": "Cardiología", "descripcion": "...", "requierePase": true }
  ],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```
