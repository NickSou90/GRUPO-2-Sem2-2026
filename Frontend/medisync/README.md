# mediSync — Frontend Flutter

La interfaz se organiza por rol.
Los nombres de carpetas y archivos usan `snake_case`.

```text
lib/
  main.dart                    Punto de entrada
  app.dart                     Configuración de MaterialApp
  ui/
    estilos/app_theme.dart     Tema y valores visuales compartidos
    componentes/               Widgets reutilizados entre roles
    compartidas/               Inicio, iniciar sesión y novedades
    paciente/                  Funcionalidades del paciente
    administrador/             Funcionalidades del administrador
    medico/                    Funcionalidades del médico
    funcionario/               Funcionalidades del funcionario
  data/
    services/                  Acceso HTTP, almacenamiento y plugins
    repositories/              Acceso y transformación de datos
  domain/
    models/                    Modelos de dominio
```

## Estilos y componentes

Editar `ui/estilos/app_theme.dart` para cambiar colores, tipografías, espacios,
bordes, anchos y los estilos de botones, formularios y tarjetas. Los colores
iniciales provienen de `src/styles.css` del mockup. `app.dart` aplica el tema
a toda la aplicación; las pantallas usan `Theme.of(context)`.

En `ui/componentes/` están:

- `BarraNavegacion`: recibe opciones y callbacks; muestra enlaces en ventanas
  amplias y un menú en ventanas pequeñas. La pantalla que la usa proporciona
  las opciones correspondientes al rol, cuando exista una sesión.
- `BotonPrincipal`: botón con icono opcional y estado de carga que bloquea envíos.
- `CampoFormulario`: campo con etiqueta, validación y callbacks del formulario.
  Si se pasa un controlador, quien lo crea es responsable de liberarlo.
- `Tarjeta`: contenedor con el estilo común y espaciado configurable.
- `previews.dart`: previews aisladas del inicio y los componentes, para móvil
  y escritorio. Se pueden abrir en el Widget Previewer de Flutter.

## Agregar una funcionalidad

Ubicar cada pantalla dentro del rol correspondiente. Por ejemplo:

```text
ui/paciente/reservar_orden/
  reservar_orden_view.dart
  reservar_orden_view_model.dart
  componentes/                 Solo si necesita widgets exclusivos
```

La vista presenta datos y delega las acciones al ViewModel. Crear el ViewModel
con `ChangeNotifier` cuando haya estado o acciones que manejar e inyectar sus
repositorios por constructor. Los repositorios usan servicios y entregan modelos
de dominio; las vistas no realizan llamadas HTTP. Agregar casos de uso cuando
la lógica compleja o compartida lo requiera.

## Servicios HTTP

Todo el transporte queda en `lib/data/services/api_client.dart` (paquete
`http`). Un `ApiClient` recibe el token por constructor (`TokenProvider`;
hoy `TokenProviderFijo` con `// STUB session` hasta que exista el módulo de
sesión) y clasifica los errores por código de estado en `api_error.dart`
(`ProblemDetail` RFC 7807 del backend; el `detail` llega en español y se
muestra tal cual).

Correr contra el backend local:

```sh
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

Ejemplo en un repositorio:

```dart
class TurnosRepository {
  final ApiClient api;
  TurnosRepository(this.api);

  Future<Map<String, Object?>> formularioAlta() => api.get('/api/turnos/formulario-alta');

  Future<Map<String, Object?>> previsualizarSuspension(int turnoId, String tipo) =>
      api.post('/api/turnos/$turnoId/suspension/previsualizar', cuerpo: tipo);
}
```

Consumo de errores (todas las pantallas muestran igual):

```dart
try {
  final resultado = await repositorio.previsualizarSuspension(51, 'TEMPORAL');
  // armado del estado desde el JSON
} on ApiError catch (error) {
  switch (error) {
    case ErrorDatosInvalidos(:var mensajeDeBackend): // 400
      mostrarError(mensajeDeBackend);
    case ErrorNoEncontrado(:var mensajeDeBackend): // 404
      mostrarError(mensajeDeBackend);
    case ErrorSesion(): // 401/403
      navegarASesion();
    case ErrorConflicto(:var mensajeDeBackend): // 409
      mostrarError(mensajeDeBackend);
    case ErrorServidor() || ErrorConexion():
      mostrarError('Ocurrió un problema, probá de nuevo.');
  }
}
```

Convenciones:

- Las rutas son relativas a la base (`/api/turnos`); los query parameters se
  pasan en el mapa de `get`, no concatenados a mano.
- Los POST/PATCH serializan con `Content-Type: application/json`; el cuerpo
  admite `Map`/`List` o valores primitivos (el preview de suspensión espera
  la string cruda `"TEMPORAL"`).
- Sin reintentos automáticos: si un flujo requiere reintentar, se decide en
  el repositorio o en el ViewModel.
- Métodos nuevos del cliente (ej. `multipart` para CSV) entran por PR a
  `api_client.dart`; no se agrega transporte directo en repositorios.
- En los tests, inyectar un `http.MockClient` por el parámetro `cliente`
  (referencia: `test/data/services/api_client_test.dart`).

El inicio actual es una pantalla de bienvenida que utiliza el tema y los
componentes compartidos. Las carpetas con `.gitkeep` reservan las funcionalidades
del mockup y las capas de datos: todavía no implementan pantallas, autenticación
ni conexiones al backend. Reemplazar esos archivos al agregar código real.

## Ejecutar y verificar

Desde `Frontend/medisync`:

```sh
flutter pub get
flutter run
flutter analyze
flutter test
```
