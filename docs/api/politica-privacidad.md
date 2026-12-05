# API · Política de privacidad del paciente (V20)

La Ley 18.331 (art. 9 y 13) pide que el paciente sepa qué se hace con sus datos y dé su consentimiento
expreso. MediSync lo registra así:

- **Pacientes nuevos:** aceptan la política con una casilla al registrarse (`aceptaPrivacidad` en
  [`POST /api/pacientes/registro`](registro-paciente.md)).
- **Pacientes con cuenta anterior, o cuando cambia la política:** al entrar al portal la app consulta el
  estado y, si falta, muestra un aviso que no se cierra sin aceptar (la otra salida es cerrar sesión).

Cada paciente guarda en `paciente.privacidad_version` la versión aceptada y en
`paciente.privacidad_aceptada_en` cuándo. La versión vigente es `PoliticaPrivacidad.VERSION_VIGENTE` en el
backend y `versionPoliticaPrivacidad` en el front (`lib/ui/compartidas/privacidad/politica_privacidad.dart`);
el texto está en los `.arb` (`privSec…`).

**Cambiar la política:** actualizar el texto en los `.arb` y la fecha en las **dos** constantes. Todos los
pacientes la vuelven a aceptar al entrar.

Ambas rutas requieren `Authorization: Bearer <accessToken>` y perfil **PACIENTE** (otro perfil: `403`).

## GET /api/pacientes/privacidad

**200 OK**

```json
{ "versionVigente": "2026-12-04", "versionAceptada": null, "aceptadaEn": null, "pendiente": true }
```

## POST /api/pacientes/privacidad/aceptacion

Sin cuerpo. Acepta la versión vigente. Si ya estaba aceptada no cambia nada y conserva la fecha original.

**200 OK**

```json
{
  "versionVigente": "2026-12-04", "versionAceptada": "2026-12-04",
  "aceptadaEn": "2026-12-04T13:00:00Z", "pendiente": false
}
```
