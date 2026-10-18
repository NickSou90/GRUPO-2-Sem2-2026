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
