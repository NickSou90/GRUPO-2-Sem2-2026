# Autenticación en dos pasos (2FA) — propuesta en pausa

**Estado:** en pausa (18/11/2026). No se implementa por ahora.
**Consigna recibida:** "Crear un autenticador en dos pasos, para web y móvil".

## Por qué quedó en pausa

La opción más barata y sólida depende de un servicio externo: la MFA de Supabase Auth
más una app autenticadora en el celular del usuario. No es una funcionalidad propia
del sistema, y hacerla propia (por ejemplo, con códigos por correo) cuesta bastante
más y gasta la cuota de Resend. Queda documentada para retomarla si el grupo o
quien dio la consigna lo pide.

## Contexto actual

- El login (CU 1.1) lo hace el backend contra Supabase Auth (`POST /api/auth/login`).
  El backend valida el JWT de Supabase en cada pedido (resource server con JWKS ES256).
- El front, tanto web como móvil, no renueva el token: la sesión dura lo que dura el
  access token, alrededor de 1 hora.
- Hoy no existe ningún segundo factor.

## Opciones evaluadas

| Opción | Cómo funciona | A favor | En contra |
|---|---|---|---|
| **A. TOTP con la MFA de Supabase** (recomendada si se retoma) | El usuario escanea un QR una sola vez con una app autenticadora (Google Authenticator, Microsoft Authenticator, Authy). En cada login, después de la contraseña, ingresa un código de 6 dígitos. El token pasa de `aal1` a `aal2` | Gratis y nativo de Supabase. Funciona igual en web y móvil. No necesita tablas propias (los factores viven en `auth.mfa_factors`) | Hay que instalar una app. Supabase no da códigos de recuperación |
| B. Código por correo (Resend) | El backend genera un código, lo manda por correo y lo valida | No hay que instalar nada | Implementación propia completa (tabla, vencimiento, intentos, bloqueo). Gasta la cuota de Resend (100 por día en el plan gratis), que comparte con activación y recuperación |
| C. SMS | MFA por teléfono de Supabase con Twilio u otro proveedor | Es lo más conocido para el usuario | Es pago: descartada |

## Plan si se retoma la opción A

> Verificar los endpoints contra la documentación vigente de Supabase Auth antes de implementar.

### Backend

1. **Enrolar:** `POST /api/auth/2fa` llama a `POST {SUPABASE_URL}/auth/v1/factors` (`factor_type: totp`)
   con el token del usuario y devuelve el QR y el secreto para cargarlo a mano.
2. **Confirmar el enrolamiento:** `POST /api/auth/2fa/verificar` llama a `/factors/{id}/challenge`
   y después a `/factors/{id}/verify` con el primer código.
3. **Login con segundo paso:** si el usuario tiene un factor verificado, el login responde
   "falta segundo factor" junto con el id del factor. El front pide el código y llama a un
   endpoint que hace el challenge y el verify, y devuelve la sesión `aal2`.
4. **Regla de seguridad:** en `SesionJwtAuthenticationConverter` o en `WebSecurityConfig`,
   si el usuario tiene un factor y el JWT trae `aal = aal1`, responder 403.
5. **Quitar el 2FA:** un endpoint del propio usuario (pidiendo un código válido) y un
   endpoint de admin para el caso "perdí el celular", que llama a
   `DELETE /auth/v1/admin/users/{id}/factors/{factorId}` con la secret key.
6. Tests unitarios y de integración, y documentación en `docs/api`.

### Front (web y móvil)

- Pantalla "Activar verificación en dos pasos" en el perfil: QR, secreto copiable y
  campo para el primer código.
- Paso extra en el login para ingresar el código de 6 dígitos.
- Opción para desactivar el 2FA desde el perfil.

## Decisiones pendientes con el grupo

1. **A quién aplica:** obligatorio para todos, obligatorio solo para perfiles internos
   (admin, funcionario, médico) y opcional para pacientes, u opcional para todos.
   La sugerencia es la segunda.
2. **Método:** TOTP (A), correo (B) o ambos.
3. **Recuperación:** reseteo por un admin (lo más simple) o códigos de recuperación
   propios (más trabajo).
4. **Alcance de "para web y móvil":** puede significar que el 2FA funcione en las dos
   apps (lo que plantea este documento) o que el segundo paso sea en el celular, como
   una notificación push para aprobar el ingreso. La segunda lectura implica mucho más
   trabajo. Conviene confirmarlo con quien dio la consigna.

## Relacionado

Si se implementa, conviene resolver antes la renovación del token (refresh) en el front.
Si no, el usuario tendría que pasar los dos pasos cada hora.
