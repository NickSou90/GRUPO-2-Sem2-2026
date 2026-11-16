# mediSync — Frontend Flutter

La interfaz se organiza por rol.
Los nombres de carpetas y archivos usan `snake_case`.

```text
lib/
  main.dart                    Punto de entrada
  app.dart                     Configuración de MaterialApp.router
  routing/                     Rutas y configuración de go_router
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

## Mis turnos del médico

La sección consulta `GET /api/turnos/mios` con la sesión activa y permite filtrar
por `minimoReservas` y `maximoReservas`. El backend devuelve `cantidadReservas`
junto con cada turno. También consulta `GET /api/especialidades` y filtra el
listado localmente por nombre, mostrando si cada especialidad requiere pase
previo.

## Cartelera institucional

Las novedades se muestran públicamente desde `GET /api/anuncios`, incluso antes
de iniciar sesión. Solo el funcionario autenticado publica en `POST
/api/anuncios` como `multipart/form-data`, con título, texto opcional y hasta
cinco imágenes JPG, PNG o WEBP (5 MB por imagen).

En `ui/componentes/` están:

- `BarraNavegacion`: recibe opciones y callbacks; muestra enlaces en ventanas
  amplias y un menú en ventanas pequeñas. Centraliza el diseño de todas las
  barras. Las opciones sin callback se muestran deshabilitadas.
- `BotonPrincipal`: botón con icono opcional y estado de carga que bloquea envíos.
- `CampoFormulario`: campo con etiqueta, validación y callbacks del formulario.
  Si se pasa un controlador, quien lo crea es responsable de liberarlo.
- `Tarjeta`: contenedor con el estilo común y espaciado configurable.

## Agregar una funcionalidad

### Routing y acceso temporal

Ver la [guía paso a paso de routing](lib/routing/README.md), con el ejemplo
completo de paciente y los pasos para agregar una ruta nueva.

`routing/ruta_app.dart` define los nombres y paths de las rutas.
`routing/app_router.dart` asocia cada ruta con una vista; `app.dart` crea y
libera el router durante el ciclo de vida de la aplicación.

| Ruta | Pantalla |
| --- | --- |
| `/` | Inicio público |
| `/paciente` | Inicio del paciente |
| `/medico` | Inicio del médico |
| `/funcionario` | Inicio del funcionario |
| `/administrador` | Inicio del administrador |

El bloque «Acceso temporal por rol» de `InicioView` tiene cuatro botones para
explorar estos inicios como usuario genérico, sin crear una sesión. Cada inicio
está en la carpeta `inicio/` de su rol y permite volver al inicio público.
Las opciones de las barras cuyas pantallas aún no existen están deshabilitadas.

Se navega por nombre, por ejemplo `context.goNamed(RutaApp.paciente.name)`.
En web se conserva la estrategia predeterminada con `#`, por ejemplo
`/#/paciente`, para abrir y recargar las URLs sin configurar reescrituras en
el servidor. El router también recibe los cambios de URL del navegador.

Para agregar una sección, crear la vista en su rol, registrar el destino en
`RutaApp` y su `GoRoute` en `app_router.dart`, y conectar el callback de la barra.
Las futuras subsecciones pueden registrarse como rutas hijas del rol.
Cuando exista autenticación, agregar las redirecciones por sesión/rol en el
router y retirar el bloque temporal de `InicioView`.

### Recorrido de atención médica

El acceso a la consulta y al pase comienza en **Mis turnos**:

1. `/medico/turnos`: agenda semanal, de domingo a sábado. A la izquierda se
   muestran únicamente los días con turnos habilitados del médico. Al elegir
   un día, todas sus consultas se muestran juntas a la derecha, ordenadas por
   horario y sin separar las franjas. Elegir un día no cambia de página.
2. `/medico/turnos/:turnoId/consultas`: ruta compatible con el acceso anterior;
   muestra la agenda de dos paneles.
3. `/medico/turnos/:turnoId/consultas/:reservaId`: formulario de la consulta seleccionada.
4. `/medico/turnos/:turnoId/consultas/:reservaId/pase`: pase opcional, disponible
   después de registrar esa consulta en el backend.

La URL anterior `/medico/registrar-consulta` redirige a Mis turnos.
`/medico/otorgar-pase` permite otorgar un pase independiente desde la barra.
Las rutas de consulta verifican que la reserva corresponda al
turno y que este pertenezca al médico de la sesión. Estas comprobaciones de
navegación no sustituyen la autorización del servidor.

`crearAppRouter` recibe opcionalmente una `AgendaMedica` con `medicoId`,
`turnos`, `reservas` y `especialidades`. Los datos deben provenir de la sesión
y de los repositorios; por defecto las listas están vacías. Cada reserva
necesita su `id` real para poder abrirse. La interfaz identifica la consulta
agendada por esa reserva y conserva el paciente sin pedir una nueva cédula.

Los formularios conservan borradores independientes por reserva durante la
vida del router, incluso al navegar al pase y regresar. Las consultas se
registran mediante `POST /api/consultas` y los pases mediante `POST /api/pases`,
con el token de la sesión activa. El pase requiere especialidad, cédula y
vencimiento. Los indicadores de éxito se muestran después de la respuesta del
servidor. Recargar la aplicación elimina los borradores locales.

La agenda médica utiliza los repositorios HTTP; no incluye datos ficticios
ni un modo de demostración. Las pruebas inyectan sus propios datos.

### Barras de navegación

El inicio compartido muestra una lista de novedades de ejemplo y usa
`NavbarPublica` (Iniciar sesión y Registrarse), ubicada en
`ui/compartidas/componentes/`. Ambos botones permanecen visibles en móvil y
escritorio y abren la card independiente del formulario correspondiente en un
diálogo desplazable. Se cierra con el icono Cerrar, al pulsar fuera o al volver
atrás, conservando la lista.

Los formularios tienen vistas y ViewModels independientes:

- `ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart` y
  `iniciar_sesion_view_model.dart`.
- `ui/paciente/registrarse/registro_view.dart` y `registro_view_model.dart`.

Cada vista es una `Tarjeta` con su propio `Form`, validación y ViewModel.
Inicio de sesión pide correo y contraseña y se abre como página completa.
Registro pide C.I., correo, contraseña de al menos 8 caracteres y confirmación.
`mostrarRegistro` presenta la tarjeta en un diálogo; también se puede usar la
vista fuera de un diálogo. Cada vista crea su
ViewModel y lo libera en `dispose`, cuando se desmonta. Al volver a abrir,
el formulario empieza vacío.

El registro usa `RegistroViewModel` → `RegistroPacienteRepositoryHttp` → `ApiClient` y envía
`POST /api/pacientes/registro` sin token, con las claves `ci`, `email`
y `password` del controlador actual. La confirmación de contraseña no se envía.
La pantalla bloquea envíos repetidos, conserva los campos ante un error y
muestra «Cuenta creada» solo si la respuesta contiene un `usuarioId` válido.
El registro no inicia sesión, no guarda tokens y no navega al área del paciente;
el botón «Listo» cierra el aviso de éxito y mantiene la pantalla de origen.
No hay modo de demostración ni datos precargados en el registro.

Para usarlo con el servidor, configurar `API_BASE_URL` (por defecto
`http://localhost:8080`), iniciar el backend con su conexión a la base de datos
y las variables `SUPABASE_URL` y `SUPABASE_ANON_KEY`, y usar la C.I. de un paciente
del padrón que todavía no esté registrado. En web, el origen del frontend debe
estar permitido por CORS (`MEDISYNC_CORS_ORIGINS`; por defecto,
`http://localhost:3000`). Por ejemplo:

```sh
flutter run -d chrome --web-port=3000 --dart-define=API_BASE_URL=http://localhost:8080
```

`WebSecurityConfig` permite el registro público y `PacienteController` atiende
la solicitud. Las pruebas del frontend usan respuestas HTTP controladas y no
crean cuentas en Supabase. El detalle del flujo y las pruebas de persistencia
está en [Registro de paciente](../../docs/api/registro-paciente.md).

Las pantallas autenticadas, incluido el inicio propio de cada rol, deben usar
su variante:

- `NavbarAdmin`: Inicio, Usuarios, Pacientes, Especialidades y Consultorios.
- `NavbarMedico`: Inicio, Mis turnos y Novedades. Registrar consulta y otorgar
  pase se abren desde una consulta seleccionada dentro de Mis turnos.
- `NavbarFuncionario`: Inicio, Alta de turno, Suspender turno y Emitir orden.
- `NavbarPaciente`: Inicio, Reservar orden e Historia clínica.

Cada variante de usuario está en la carpeta de su rol y solo define sus secciones:
el diseño y el comportamiento responsive siguen en `BarraNavegacion`.
Recibe `seccionActual` y `onSeleccionar`, con un enum específico del rol
para identificar destinos sin depender del texto visible:

```dart
NavbarAdmin(
  seccionActual: SeccionAdmin.usuarios,
  onSeleccionar: (seccion) {
    // Delegar al contenedor o sistema de navegación de la pantalla.
  },
)
```

`InicioView` también recibe `onSeleccionar` para que un contenedor pueda
reemplazar la apertura de los diálogos por otra acción. Las barras no resuelven
sesiones ni permisos; cuando se implemente
la autenticación, el contenedor elegirá la variante según la sesión.

### Pantallas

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
`TokenProviderSesion`, que lee el JWT de la sesión iniciada en `SesionActual`)
y clasifica los errores por código de estado en `api_error.dart`
(`ProblemDetail` RFC 7807 del backend; el `detail` llega en español y se
muestra tal cual).

Correr contra el backend local:

```sh
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

Las cuatro cargas masivas usan `POST /api/altaMasiva/{especialidad,paciente,consultorios,usuario}`
con un multipart `archivo`. El selector adjunta el contenido del CSV y la vista
muestra el total, las altas y el detalle de filas rechazadas. Las cabeceras
deben respetar exactamente estos nombres y orden:

| Tipo | Columnas |
| --- | --- |
| Especialidades | `nombre,descripcion,requierePase` |
| Pacientes | `cedula,nombre,apellido,email` |
| Consultorios | `numero,piso` |
| Usuarios internos | `perfil,cedula,nombre,apellido,email,especialidad` |

Para médicos, `especialidad` es el nombre exacto de una especialidad existente;
para funcionarios y administradores debe quedar vacía. El perfil se escribe
como `MEDICO`, `FUNCIONARIO` o `ADMINISTRADOR`. Hay archivos sintéticos de
ejemplo en `testdata/csv-import/`.

El listado administrativo de especialidades consulta `GET /api/especialidades`
con paginación y permite configurar el pase previo mediante
`PATCH /api/especialidades/{id}/pase-previo` con el cuerpo
`{"requierePase":true}` o `{"requierePase":false}`. Antes de guardar, la
pantalla solicita confirmación e informa que el cambio aplica a nuevas
reservas. El listado y la modificación requieren un token válido con permisos
de administrador.

La pantalla del funcionario para emitir órdenes consulta
`GET /api/reservas/pendientes-emision` con filtros opcionales `identificador`,
`nombre`, `cedula` y `medico`, y emite una reserva con
`POST /api/reservas/{id}/emitir`. La respuesta incluye el PDF en Base64 y el
frontend lo descarga en la versión web. La búsqueda devuelve reservas del día
que sigan pendientes; el backend conserva las validaciones de fecha, horario,
rol y estado al emitir.

Las pantallas que llaman al backend toman el token de la sesión iniciada (CU
1.1): el router entrega `SesionActual` a cada vista y la vista se la pasa a la
fábrica de su repositorio (`crear...Repository(sesion: ...)`), que arma el
`ApiClient` con `TokenProviderSesion`. Sin sesión iniciada, el `ApiClient` lanza
`ErrorSesion` antes de llamar al backend. No se debe guardar ni distribuir un
token en el código o en builds de producción. La creación de
usuarios internos depende además de que el backend tenga habilitada la
integración de activación en Supabase Auth.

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
- `postMultipart` agrega archivos con autenticación y conserva el manejo de
  errores común del cliente; no fija manualmente el `Content-Type` del boundary.
- Sin reintentos automáticos: si un flujo requiere reintentar, se decide en
  el repositorio o en el ViewModel.
- Métodos nuevos del cliente entran por PR a `api_client.dart`; no se agrega
  transporte directo en repositorios.
- En los tests, inyectar un `http.MockClient` por el parámetro `cliente`
  (referencia: `test/data/services/api_client_test.dart`).

El inicio actual es una pantalla de bienvenida que utiliza el tema y los
componentes compartidos. Algunas rutas siguen siendo placeholders; la
autenticación real tampoco está implementada. Las carpetas con `.gitkeep`
reservan las funcionalidades del mockup y las capas de datos pendientes.
Reemplazar esos archivos al agregar código real.

## Ejecutar y verificar

Desde `Frontend/medisync`:

```sh
flutter pub get
flutter run
flutter analyze
flutter test
```
