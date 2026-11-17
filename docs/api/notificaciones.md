# API · Notificaciones y recordatorios (RF-35)

## Recordatorio de consulta

Cada 15 minutos, una tarea busca las reservas no canceladas con la consulta dentro de las próximas 48 horas y
les envía un recordatorio por interfaz, correo y push. Cada reserva recibe un solo recordatorio.

Se revisa todo el plazo de 48 horas, no solo la marca exacta. Así, una reserva hecha con menos de 48 horas
de anticipación también recibe su recordatorio, y un corte de la tarea no hace perder avisos. Los pacientes
dados de baja no reciben recordatorios.

El push usa Firebase Cloud Messaging (FCM) cuando el backend tiene credenciales: `FIREBASE_CREDENTIALS_JSON` (contenido JSON de la cuenta de servicio; prioridad en Render) o, en local, `FIREBASE_CREDENTIALS_PATH` (ruta al archivo). La app de Firebase del backend se llama `medisync`. Sin credenciales, el push queda en modo mock: se registra como `[MOCK FCM]` y el resto del sistema sigue funcionando, incluida la notificación en interfaz y el correo. Si las credenciales están configuradas pero son inválidas o inaccesibles, el push también queda en mock y el backend sigue operativo.

El correo se envía por Resend cuando está configurada `RESEND_API_KEY` (activa en Render desde el 05/11/2026); sin esa clave queda en modo mock.

La tarea de recordatorios RF-35 corre cada 15 minutos. En Render, las tareas programadas se pausan tras 15 minutos sin tráfico, por lo que el recordatorio puede demorarse; esta limitación conocida no se modifica aquí.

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
| 403 | El perfil no es paciente |

## Registro del token FCM del dispositivo

Estos endpoints permiten que la app móvil registre el token FCM del dispositivo del paciente para recibir push (RNF-10). Los avisos de consultas disponibles (RF-16), pases otorgados (RF-17) y recordatorios (RF-35) se envían a cada token registrado. El paciente se obtiene de la sesión autenticada, nunca del body. Ambos endpoints requieren `Authorization: Bearer <JWT Supabase>` y el perfil **PACIENTE**.

### `POST /api/notificaciones/dispositivos`

Registra el token del dispositivo al iniciar sesión. El body es:

```json
{"token":"dKj8x2...fcm-token-del-dispositivo"}
```

Ejemplo:

```bash
curl -i -X POST http://localhost:8080/api/notificaciones/dispositivos \
  -H "Authorization: Bearer $TOK_PACIENTE" \
  -H 'Content-Type: application/json' \
  -d '{"token":"<token-fcm-del-dispositivo>"}'
```

La respuesta de éxito es `204 No Content`. La operación es idempotente: repetirla no duplica el registro. Si el token estaba registrado a nombre de otro paciente, se reasigna al paciente autenticado y también responde `204`.

### `DELETE /api/notificaciones/dispositivos`

Da de baja el token al cerrar sesión. Usa el mismo body JSON; un body en `DELETE` es válido:

```bash
curl -i -X DELETE http://localhost:8080/api/notificaciones/dispositivos \
  -H "Authorization: Bearer $TOK_PACIENTE" \
  -H 'Content-Type: application/json' \
  -d '{"token":"<token-fcm-del-dispositivo>"}'
```

La respuesta es siempre `204 No Content`, aunque el token no exista o pertenezca a otro paciente. La baja es best-effort y no revela si el token estaba registrado; no se devuelve `404`.

| Código | Cuándo |
|---|---|
| 204 | Registro correcto/idempotente o baja best-effort |
| 400 | Token ausente o vacío (respuesta `ProblemDetail`); también si el body no es JSON válido |
| 401 | Falta el JWT Supabase, no es válido, o la sesión no identifica a un paciente activo (p. ej. usuario inexistente o dado de baja) |
| 403 | La sesión no tiene perfil PACIENTE |

FCM puede dar de baja automáticamente un token que ya no está registrado (`UNREGISTERED`). Esta limpieza es transparente para la app: el endpoint de baja no necesita invocarse por ese motivo.
| 404 | `DELETE /{id}`: la notificación no existe, es de otro usuario o ya estaba borrada |
