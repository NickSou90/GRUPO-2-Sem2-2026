# Idiomas (l10n)

La app se muestra en español o en inglés. Por defecto usa el idioma del
dispositivo (si no es español ni inglés, español); el usuario puede elegirlo en
**Preferencias → Idioma** y la elección se guarda en el dispositivo.

## Archivos

| Archivo | Qué es |
|---|---|
| `app_es.arb` | Textos en español. Es la **plantilla**: todo texto nuevo se agrega primero acá. |
| `app_en.arb` | Los mismos textos en inglés. |
| `app_localizations*.dart` | **Generados** a partir de los `.arb`. No editarlos a mano. |
| `idioma_app.dart` | Elección de idioma (`IdiomaController`), resolución y la extensión `context.textos`. |
| `fechas.dart` | Nombres de días y meses y fechas escritas («5 de noviembre de 2026» / «November 5, 2026») en el idioma activo. Usarlo en vez de listas de meses propias. |
| `../../l10n.yaml` | Configuración del generador. |

## Agregar un texto

1. En `app_es.arb`, agregar la clave y el texto en español:

   ```json
   "reservaConfirmada": "Reserva confirmada",
   ```

2. En `app_en.arb`, la misma clave en inglés:

   ```json
   "reservaConfirmada": "Booking confirmed",
   ```

3. Regenerar (también lo hacen `flutter run` y `flutter test` solos):

   ```powershell
   flutter gen-l10n
   ```

4. Usarlo en el widget:

   ```dart
   import '../../l10n/idioma_app.dart'; // ruta relativa según la carpeta

   Text(context.textos.reservaConfirmada)
   ```

`context.textos` nunca es nulo: si el widget se monta sin traducciones
(por ejemplo, un test con un `MaterialApp` propio) devuelve los de español.

### Textos con datos

```json
"saludoUsuario": "Hola, {nombre}",
"@saludoUsuario": { "placeholders": { "nombre": { "type": "String" } } },
```

```dart
Text(context.textos.saludoUsuario(sesion.nombre))
```

Para cantidades usar plural (`{cantidad, plural, =1{1 turno} other{{cantidad} turnos}}`)
en vez de armar la frase con `if`.

## Convenciones

- **Nombres de clave:** camelCase, con el área primero (`loginTitulo`,
  `perfilGuardar`, `comunReintentar`). Los textos repetidos en varias pantallas
  van con prefijo `comun`.
- **Español:** tuteo ("ingresa", "puedes") y mayúscula solo en la primera
  palabra y nombres propios.
- **No traducir:** nombres propios (MediSync), datos que vienen del backend
  (nombres, especialidades, anuncios) ni los nombres de idioma del selector
  ("Español", "English").
- **Tests:** corren en español (`test/flutter_test_config.dart` fija `es-UY`),
  así que pueden seguir buscando los textos en español.

## Errores del backend

Cada error de la API trae, además del `detail` en español, un `codigo`
estable (p. ej. `TURNO_SIN_CUPOS`) y, si el mensaje tiene datos variables,
`parametros` (p. ej. `{"id": "12"}`). `ApiClient` los traduce con
`traducirErrorBackend` (`errores_backend.dart`); en español, o si el código no
se conoce, se muestra el `detail` tal cual.

Para agregar un mensaje nuevo en el backend:

1. Lanzar la excepción con su mensaje en español, como siempre.
2. Agregarlo en `CatalogoErrores.java` (backend) con un código nuevo; los
   datos variables van como `{nombre}`. `CatalogoErroresTest` falla si falta.
3. En el front, agregar la clave `err<Codigo>` (p. ej. `errTurnoSinCupos`) en
   los dos `.arb` y una línea en el `switch` de `errores_backend.dart`.

Los códigos no se cambian una vez publicados.

## Agregar un idioma

1. Crear `app_<código>.arb` (por ejemplo `app_pt.arb`) con todas las claves.
2. Agregar el valor en `PreferenciaIdioma` (`idioma_app.dart`) con su código y
   su nombre en ese idioma.
