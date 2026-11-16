# API — Formulario de contacto

Formulario público «Contacto» de la web (`/contacto`). Cada mensaje genera dos correos por Resend:

1. **Al centro** (`medisync.contacto.destino`, por defecto `proyectomedisync@gmail.com`), con nombre, correo, fecha y mensaje. Lleva `reply_to` = el correo de quien escribió: al contestarlo desde la casilla del centro, la respuesta le llega directo.
2. **A quien escribió**, una confirmación de texto fijo ("Recibimos tu mensaje…"). **No repite el nombre ni el mensaje**: la dirección no se verifica, así que si los repitiera cualquiera podría mandar un texto propio a un tercero desde el dominio de MediSync.

Los correos salen en segundo plano con un reintento (igual que el resto de las notificaciones); la respuesta HTTP no espera a Resend.

## `POST /api/contacto` 🌐 público

Sin token (si llega un `Authorization`, se ignora).

```json
{ "nombre": "Ana Pérez", "email": "ana@correo.com", "mensaje": "Quisiera saber..." }
```

| Respuesta | Cuándo |
| --- | --- |
| `204 No Content` | Mensaje aceptado. |
| `400` `datos-invalidos` | Falta un campo, el correo no es válido (incluye dominios reservados como `example.com`), el nombre supera 100 caracteres o el mensaje 2000. |
| `429` `demasiados-mensajes` | Se superó alguno de los límites de la tabla siguiente. |

## Límites

| Límite | Valor | Para qué |
| --- | --- | --- |
| Por correo | 3 mensajes por hora | Que una misma persona no repita envíos |
| Total por hora | 10 mensajes | Frenar ráfagas, aunque cambien el correo en cada envío |
| Total por día (24 h corridas) | 20 mensajes, o sea hasta 40 correos | Que el formulario nunca agote la cuota diaria de Resend (100 correos en el plan gratuito), que comparte con la activación de cuentas, la recuperación de contraseña y los recordatorios |

Los límites viven en memoria (una sola instancia del backend) y se reinician con el servidor. Un límite por IP o un captcha quedan pendientes (D-027).
