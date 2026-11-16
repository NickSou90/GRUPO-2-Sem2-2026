# API — Formulario de contacto

Formulario público «Contacto» de la web (`/contacto`). Cada mensaje genera dos correos por Resend:

1. **Al centro** (`medisync.contacto.destino`, por defecto `proyectomedisync@gmail.com`), con nombre, correo, fecha y mensaje. Lleva `reply_to` = el correo de quien escribió: al contestarlo desde la casilla del centro, la respuesta le llega directo.
2. **A quien escribió**, como constancia: una copia de lo que envió.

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
| `429` `demasiados-mensajes` | Más de 3 mensajes por correo, o más de 30 en total, en la última hora. |

El límite vive en memoria (una sola instancia del backend) y se reinicia con el servidor. Existe porque la ruta es pública y manda correos reales desde el dominio de MediSync.
