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
  amplias y un menú en ventanas pequeñas. Centraliza el diseño de todas las
  barras. Las opciones sin callback se muestran deshabilitadas.
- `BotonPrincipal`: botón con icono opcional y estado de carga que bloquea envíos.
- `CampoFormulario`: campo con etiqueta, validación y callbacks del formulario.
  Si se pasa un controlador, quien lo crea es responsable de liberarlo.
- `Tarjeta`: contenedor con el estilo común y espaciado configurable.

## Agregar una funcionalidad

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
Inicio de sesión pide correo y contraseña; registro pide nombre, correo,
contraseña y confirmación. Los botones muestran un resultado simulado:
no se envían datos ni se crean cuentas o sesiones reales.
Las funciones `mostrarIniciarSesion` y `mostrarRegistro` presentan cada card;
también se pueden usar las vistas fuera de un diálogo. Cada vista crea su
ViewModel y lo libera en `dispose`, cuando se desmonta. Al volver a abrir,
el formulario empieza vacío.

Las pantallas autenticadas, incluido el inicio propio de cada rol, deben usar
su variante:

- `NavbarAdmin`: Inicio, Usuarios, Pacientes, Especialidades y Consultorios.
- `NavbarMedico`: Inicio, Registrar consulta y Otorgar pase.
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
