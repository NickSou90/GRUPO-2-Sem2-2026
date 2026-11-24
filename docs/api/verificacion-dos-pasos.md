# API — Verificación en dos pasos (2FA por correo)

Segundo factor **opcional** para cualquier perfil (paciente, médico, funcionario, administrador), en web y en móvil. Cada usuario lo activa o desactiva desde la pantalla **Seguridad** (menú del usuario, arriba a la derecha), donde también está el cambio de contraseña. Con la verificación activa, después de la contraseña el login pide un código de 6 dígitos que llega por correo (Resend).

Propuesta y decisiones: [`docs/propuestas/autenticacion-dos-pasos.md`](../propuestas/autenticacion-dos-pasos.md). Migración: `V13__verificacion_dos_pasos.sql`.

## Flujos

### Activar (desde el perfil)

1. El usuario toca el interruptor y escribe su **contraseña actual**.
2. `POST /api/auth/dos-pasos/solicitar-activacion`: el backend confirma la contraseña y manda un código al correo.
3. El usuario escribe el código en el mismo diálogo.
4. `POST /api/auth/dos-pasos/activar`: con el código correcto la verificación queda activa.

El código se pide también al activar para comprobar que el correo le llega antes de exigirlo en el login. Los pacientes se registran sin confirmar el correo (D-025), así que un error de tipeo se detecta en este paso.

La sesión en la que se activa sigue abierta. Las otras sesiones abiertas de ese usuario dejan de valer (ver "Sesiones verificadas").

### Iniciar sesión con la verificación activa

1. `POST /api/auth/login` con correo y contraseña, como siempre.
2. Si la contraseña es correcta, el backend cierra en Supabase la sesión recién abierta (no la entrega), manda el código y responde **`202`** `{requiereCodigo: true, correo: "a***@dominio.com"}`.
3. En la misma tarjeta del login el formulario se reemplaza por el campo del código, con las opciones "Reenviar código" y "Volver".
4. El front repite `POST /api/auth/login` con correo, contraseña y `codigo`.
   - **Código correcto:** devuelve la sesión normal (`200`) y la registra como verificada.
   - **Código incorrecto o vencido:** responde `400` y la sesión de ese intento también se cierra.

"Reenviar código" es el paso 1 otra vez: manda un código nuevo y el anterior deja de valer. La contraseña queda solo en memoria del front mientras dura el paso del código, y "Volver" la descarta.

### Desactivar (desde el perfil)

El usuario toca el interruptor y escribe su contraseña. `POST /api/auth/dos-pasos/desactivar` desactiva la verificación sin pedir código: con la sesión abierta no hay riesgo de quedar afuera de la cuenta.

### Si el usuario pierde el acceso al correo

No hay un mecanismo propio. Sin el correo tampoco puede recuperar la contraseña (RF-04), así que se resuelve como hoy: con un administrador.

## Reglas de los códigos

| Regla | Valor |
| --- | --- |
| Formato | 6 dígitos |
| Vigencia | 10 minutos |
| Intentos por código | 5; después hay que pedir otro |
| Código válido | Solo el último enviado para cada propósito (login o activación) |
| Envíos por usuario | 5 por hora; el siguiente responde `429` (cuota de Resend) |
| Almacenamiento | Solo el hash SHA-256 (con el id del usuario), nunca el código; la auditoría tampoco guarda el hash |
| Limpieza | Los códigos de más de un día se borran al generar uno nuevo |

El correo con el código es de seguridad: sale aunque el paciente haya apagado los avisos por correo (V12) y no deja aviso en la bandeja de la app.

## Sesiones verificadas

Supabase acepta la contraseña aunque el login no pase por el backend. Para que la 2FA no se saltee iniciando sesión directo contra Supabase, el backend registra en `sesion_dos_pasos` el `session_id` de cada sesión que completó el código. En cada pedido (`AuthService.sesionAutenticada`), si el usuario tiene la verificación activa y la sesión del token no está registrada, el token no autentica y la respuesta es `401` con "La sesión no completó la verificación en dos pasos.".

Las filas se borran al cerrar sesión (RF-02) y al desactivar la verificación. Las de sesiones que Supabase ya no tiene se limpian cada vez que se registra una nueva.

## Endpoints

### `POST /api/auth/login` 🌐 público (cambio)

Acepta un campo opcional `codigo`:

```json
{ "email": "ana@dominio.com", "password": "...", "codigo": "123456" }
```

| Respuesta | Cuándo |
| --- | --- |
| `200` sesión | Sin 2FA, o con 2FA y el código correcto. |
| `202` `{ "requiereCodigo": true, "correo": "a***@dominio.com" }` | Con 2FA, contraseña correcta y sin `codigo`: se envió un código. |
| `400` `codigo-dos-pasos-invalido` | El código falta, tiene otro formato, es incorrecto ("Le quedan N intentos."), venció, ya se usó o agotó los intentos. |
| `429` `demasiados-mensajes` | Más de 5 códigos en la última hora. |

Los demás errores del login (`401` credenciales, `403` cuenta sin activar o dada de baja, canal móvil) no cambian y se evalúan antes que el código.

### `GET /api/auth/dos-pasos` 🔒 autenticado

`200` `{ "activo": true }`.

### `POST /api/auth/dos-pasos/solicitar-activacion` 🔒 autenticado

```json
{ "password": "contraseña actual" }
```

| Respuesta | Cuándo |
| --- | --- |
| `202` `{ "requiereCodigo": true, "correo": "a***@dominio.com" }` | Contraseña correcta: se envió el código. |
| `400` `password-actual-incorrecta` | La contraseña no coincide. |
| `400` `datos-invalidos` | Falta la contraseña o la verificación ya está activa. |
| `429` `demasiados-mensajes` | Más de 5 códigos en la última hora. |

### `POST /api/auth/dos-pasos/activar` 🔒 autenticado

`{ "codigo": "123456" }` → `204`. Errores: `400` `codigo-dos-pasos-invalido`, o `400` `datos-invalidos` si ya estaba activa.

### `POST /api/auth/dos-pasos/desactivar` 🔒 autenticado

`{ "password": "contraseña actual" }` → `204`. Errores: `400` `password-actual-incorrecta`, o `400` `datos-invalidos` si falta la contraseña o la verificación no estaba activa.

## Base de datos (V13)

- `usuario.dos_pasos_activo boolean not null default false`.
- `codigo_dos_pasos`: `id_usuario`, `proposito` (`LOGIN` o `ACTIVACION`), `codigo_hash`, `vence_en`, `intentos`, `usado`, `creado_en`.
- `sesion_dos_pasos`: `id_sesion` (el `session_id` de Supabase), `id_usuario`, `verificada_en`.

Las dos tablas tienen FK a `usuario` con `on delete cascade`, trigger de auditoría y RLS sin acceso para `anon` ni `authenticated`. Las escrituras del login, que no tiene sesión, se auditan como proceso del sistema `LOGIN_DOS_PASOS`; las del perfil, con el usuario como actor.
