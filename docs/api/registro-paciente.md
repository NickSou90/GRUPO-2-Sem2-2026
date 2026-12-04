# CU 2.1 — Registro de paciente

El formulario web usa `POST /api/pacientes/registro`. Se conserva el contrato
original del proyecto para evitar cambios innecesarios entre los módulos.
Es una ruta pública: no requiere ni procesa un token Bearer previo.

## Solicitud y respuesta

La solicitud contiene `ci`, `email`, `password` y `aceptaPrivacidad`. Sin
`"aceptaPrivacidad": true` el alta se rechaza con `400` (Ley 18.331, art. 9:
consentimiento expreso; ver [política de privacidad](politica-privacidad.md)).
La cédula debe tener 7 u 8
dígitos y la contraseña al menos 8 caracteres. Se recortan los espacios de la
cédula y del correo; el correo se normaliza a minúsculas. La contraseña se
transmite únicamente a Supabase Auth, sin recortarla ni almacenarla en las
tablas de la aplicación.

Si la transacción se confirma, responde `201 Created` con `usuarioId`,
`nombre`, `apellido` y `email`. El nombre y apellido provienen del padrón.
La respuesta no contiene contraseñas ni tokens de sesión.

## Persistencia

1. `PacienteController` entrega la solicitud a `UsuarioService.registrarPaciente`.
2. El servicio valida los campos y bloquea la fila del paciente del padrón
   mediante `UsuarioRepository.bloquearPacientePorCiParaRegistro`.
3. Rechaza una cédula ya registrada o vinculada con Auth, y un correo ocupado
   por otro usuario. El correo que ya trae la propia fila del padrón es válido.
4. `SupabaseAuthIntegration.registrarCuenta` crea la cuenta y devuelve su UUID.
   Una respuesta de usuario ofuscado con `identities: []` se trata como cuenta
   duplicada, no como una cuenta nueva.
5. Se actualiza la misma fila `usuario`: `auth_id`, `email`, `activo=true`;
   y su fila `paciente`: `registrado=true`, `privacidad_version` (la vigente)
   y `privacidad_aceptada_en`. No se duplica al paciente ni se
   reemplazan su nombre, apellido u otros datos del padrón.
6. `saveAndFlush` verifica las restricciones de PostgreSQL. La transacción
   debe confirmarse antes de devolver éxito al navegador.

Las solicitudes simultáneas para la misma cédula se serializan mediante el
bloqueo. El índice único de correo sigue siendo la protección final ante una
colisión de dos pacientes distintos; si falla, se devuelve `409` y se revierte
el registro local.

## Errores y compensación

| Situación | Resultado |
| --- | --- |
| Datos inválidos o JSON ilegible | `400` |
| Cédula fuera del padrón | `404`, sin crear una cuenta Auth |
| Cédula o correo con cuenta previa | `409`, sin confirmar un registro nuevo |
| Supabase Auth falla | Error de proveedor, sin marcar al paciente como registrado |
| PostgreSQL falla después de crear Auth | Rollback local y eliminación compensatoria de la cuenta Auth creada |

La compensación también se ejecuta si el rollback ocurre después del flush.
Un commit correcto conserva la cuenta Auth. Si no puede eliminarse la cuenta
remota, se registra su UUID para reconciliación; `SUPABASE_SECRET_KEY` debe
estar configurada para que la API de administración pueda eliminarla. Ante un
resultado de transacción desconocido se registra la incidencia sin eliminar
una cuenta cuyo registro pudo haberse confirmado.

El registro no pide confirmar el correo: el CU 2.1 termina al crear la cuenta
y la verificación de RF-07 es la del padrón (RN-10). Por eso *Confirm email*
debe estar desactivado en Supabase (ver D-025); si estuviera activado, el login
respondería "cuenta no activada" hasta confirmar. El registro no inicia sesión
automáticamente.

## Verificación sin modificar Supabase

Desde `Backend/medisync`:

```powershell
mvn '-Dtest=RegistroPacientePersistenciaTest,RegistroPacienteTest,RegistroPacienteControllerTest,SupabaseAuthIntegrationSinRedTest' test
```

`RegistroPacientePersistenciaTest` inicia PostgreSQL local descartable, aplica
las migraciones del proyecto y no carga el `.env`. Auth se simula mediante una
conexión independiente para verificar commits y rollbacks, sin llamar al
proveedor real. No requiere Docker; los binarios de PostgreSQL se descargan
como dependencia de pruebas.

Las pruebas comprueban el `201` y las filas persistidas, los rechazos `404` y
`409`, una colisión de correo en PostgreSQL, rollback posterior al flush y
dos registros simultáneos de la misma cédula.

Referencia del caso de usuario ofuscado:
[Supabase Auth — signup](https://github.com/supabase/auth/blob/master/internal/api/signup.go).
