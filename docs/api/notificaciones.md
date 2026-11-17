# API · Notificaciones y recordatorios (RF-35)

## Recordatorio de consulta

Cada 15 minutos, una tarea busca las reservas no canceladas con la consulta dentro de las próximas 48 horas y
les envía un recordatorio por interfaz, correo y push. Cada reserva recibe un solo recordatorio.

Se revisa todo el plazo de 48 horas, no solo la marca exacta. Así, una reserva hecha con menos de 48 horas
de anticipación también recibe su recordatorio, y un corte de la tarea no hace perder avisos. Los pacientes
dados de baja no reciben recordatorios.

Correo y push funcionan hoy como mock: solo se registran en el log.

Para apagar la tarea en un backend local conectado a una base compartida, agregar al `.env`:

```properties
medisync.recordatorios.cron=-
```

## Notificaciones de la interfaz (campana de la barra)

Todos los perfiles tienen notificaciones en la interfaz: las mismas que reciben por correo o push.

| Notificación | Para | Cuándo |
|---|---|---|
| Recordatorio de consulta | Paciente | 48 horas antes de la consulta (RF-35) |
| Nueva consulta en su historia clínica | Paciente | El médico registra la consulta (RF-16) |
| Nuevo pase otorgado | Paciente | El médico otorga un pase (RF-17) |
| Activación de cuenta | Usuario interno | Alta del usuario (RF-27) |
| Recuperación de contraseña | Cualquiera | Pide restablecer la contraseña (RF-04) |

Los enlaces de activación y de recuperación de contraseña van **solo por correo**: en la interfaz queda un
aviso de que se enviaron, sin el enlace.

Todas las rutas requieren `Authorization: Bearer <accessToken>` de cualquier perfil, y cada usuario ve (y
borra) solo sus notificaciones.

### GET /api/notificaciones

Notificaciones del usuario autenticado, primero las más recientes. Parámetros opcionales: `pagina` y
`tamano` (entre 1 y 100).

**200 OK**

```json
{
  "contenido": [
    {
      "id": 3,
      "titulo": "Recordatorio de consulta",
      "mensaje": "Le recordamos su consulta de Cardiología con Marta Suárez el 04/11/2026 a las 09:30.",
      "fechaEnvio": "2026-11-02T15:00:00Z",
      "leida": false
    }
  ],
  "pagina": 0, "tamano": 20, "totalElementos": 1
}
```

`titulo` puede ser `null` en notificaciones creadas antes de la V7.

### GET /api/notificaciones/no-leidas

Cuántas notificaciones del usuario autenticado están sin leer (la bolita azul de la campana).

**200 OK**

```json
{ "cantidad": 2 }
```

### POST /api/notificaciones/leidas

Marca como leídas todas las notificaciones del usuario autenticado (al abrir la campana). Sin cuerpo.

**204 No Content**

### DELETE /api/notificaciones/{id} y DELETE /api/notificaciones

Borran de la bandeja una notificación del usuario autenticado, o todas. Solo la quitan de la interfaz: el
correo y el push ya enviados no cambian. La fila se conserva oculta (`oculta = true`, V8) porque el
recordatorio de 48 horas la usa para no repetirse: borrar un recordatorio no hace que se vuelva a enviar.

**204 No Content**

| Código | Cuándo |
|---|---|
| 400 | Paginación inválida (solo el listado) |
| 401 | Sin token o token inválido |
| 404 | `DELETE /{id}`: la notificación no existe, es de otro usuario o ya estaba borrada |
