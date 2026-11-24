# Routing de mediSync

Esta guía explica cómo se conectan las URLs, las pantallas y las barras de
navegación. Usa paciente como ejemplo completo y después muestra cómo agregar
una cuarta sección.

**Los escenarios de paciente de esta guía son ejemplos para implementar a futuro.**
Actualmente existen las rutas de inicio público, los cuatro inicios por rol
y los módulos de administrador. Administrador ya comparte su
barra entre secciones con `ShellRoute` y usa cambios sin animaciones.
Ver [navegación de administrador](../ui/administrador/README.md) para el flujo
implementado, sus URLs y cómo agregar otra pantalla.
Las vistas de reservar orden, historia clínica y mis reservas que aparecen
abajo todavía no están implementadas. Este README no las crea ni habilita
sus botones.

Todos los paths de archivos se indican desde `Frontend/medisync/`.

## Cómo funciona la configuración actual

| Archivo | Responsabilidad |
| --- | --- |
| `lib/routing/ruta_app.dart` | Define los identificadores y paths de los destinos. |
| `lib/routing/app_router.dart` | Asocia el inicio público con su vista y compone las rutas por rol. |
| `lib/routing/rutas_roles.dart` | Registra las rutas y barras compartidas de todos los roles, incluido administrador. |
| `lib/app.dart` | Crea el router, lo conecta a `MaterialApp.router` y lo libera en `dispose`. |
| `lib/ui/paciente/componentes/navbar_paciente.dart` | Define las opciones del menú y comunica la selección con `onSeleccionar`. |
| `lib/ui/paciente/inicio/inicio_paciente_view.dart` | Muestra el inicio del paciente; actualmente su barra no recibe `onSeleccionar`. |

El recorrido de un clic, una vez conectado, es:

```text
Botón de NavbarPaciente
  → onSeleccionar(SeccionPaciente.reservarOrden)
  → context.goNamed(RutaApp.pacienteReservarOrden.name)
  → GoRoute con ese nombre
  → ReservarOrdenView
```

Crear una carpeta o agregar un valor al enum del menú no registra una ruta.
Hay que asociar el destino con una vista en el router y conectar el botón.

En `RutaApp.paciente`:

- `path` vale `/paciente`: es el path usado por la URL.
- `name` vale `paciente`: es el nombre del valor del enum de Dart.
- `context.goNamed(RutaApp.paciente.name)` navega por ese nombre.

La aplicación conserva la estrategia web con `#`. Por ejemplo, el path
`/paciente` se ve como `http://localhost:PUERTO/#/paciente` en el navegador.
El fragmento `#` no se escribe en los `GoRoute`.

El bloque de acceso temporal del inicio público permite explorar los roles sin
autenticación. La configuración actual no verifica una sesión ni permisos por
rol.

### Inicio de sesión desde el landing

El acceso de inicio de sesión no es una pantalla registrada en el router. Desde
el landing, `InicioView` muestra el formulario embebido en el hero
(`IniciarSesionView(embebida: true)`), al lado de la presentación del sistema.
El registro se abre como pop-up desde el enlace «Registrate» de esa tarjeta.
`InicioView` recibe la sesión como parámetro opcional y la pasa al formulario;
`repositorioSesion` permite inyectar una implementación alternativa cuando hace
falta. El helper `mostrarIniciarSesion(context, {required sesion, repositorio})`
sigue disponible para abrir el mismo formulario como pop-up (`Dialog`
transparente con una `Tarjeta` y un botón ✕), pero el landing ya no lo usa.

Como el formulario no tiene una ruta propia, una URL directa que no esté
registrada se atiende con `errorBuilder`.

## Escenario 1: completar las tres secciones de paciente

El objetivo de este ejemplo es tener:

| URL dentro de la app | Nombre de ruta | Vista |
| --- | --- | --- |
| `/paciente` | `paciente` | `InicioPacienteView` |
| `/paciente/reservar-orden` | `pacienteReservarOrden` | `ReservarOrdenView` |
| `/paciente/historia-clinica` | `pacienteHistoriaClinica` | `HistoriaClinicaView` |

Los archivos involucrados quedarían organizados así:

```text
lib/
  app.dart
  routing/
    ruta_app.dart
    app_router.dart
  ui/
    paciente/
      componentes/
        navbar_paciente.dart
      inicio/
        inicio_paciente_view.dart
      reservar_orden/
        reservar_orden_view.dart       # Nuevo
      historia_clinica/
        historia_clinica_view.dart     # Nuevo
```

### 1. Crear las vistas que faltan

Crear `lib/ui/paciente/reservar_orden/reservar_orden_view.dart`.
Para comenzar, alcanza con una pantalla temporal:

```dart
import 'package:flutter/material.dart';

class ReservarOrdenView extends StatelessWidget {
  const ReservarOrdenView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reservar orden')),
      body: const Center(child: Text('Pantalla en construcción')),
    );
  }
}
```

Crear `lib/ui/paciente/historia_clinica/historia_clinica_view.dart` con la misma
estructura, usando la clase `HistoriaClinicaView` y el título
`Historia clínica`.

Estas pantallas mínimas permiten comprobar las rutas antes de implementar sus
formularios. Para usar la barra del paciente en ellas, seguir el paso 4.

### 2. Definir los destinos en ruta_app.dart

El archivo completo `lib/routing/ruta_app.dart` quedaría así, conservando
los destinos de los demás roles:

```dart
enum RutaApp {
  inicio('/'),
  paciente('/paciente'),
  pacienteReservarOrden('/paciente/reservar-orden'),
  pacienteHistoriaClinica('/paciente/historia-clinica'),
  medico('/medico'),
  funcionario('/funcionario'),
  administrador('/administrador'),
  adminAltaConsultorios('/administrador/alta-consultorios'),
  adminAltaEspecialidades('/administrador/alta-especialidades'),
  adminAltaPacientes('/administrador/alta-pacientes'),
  adminAltaUsuarios('/administrador/alta-usuarios'),
  adminListadoEspecialidades('/administrador/listado-especialidades'),
  adminListadoUsuarios('/administrador/listado-usuarios'),
  adminEstadisticas('/administrador/estadisticas'),
  adminAuditoria('/administrador/auditoria'),
  adminNovedades('/administrador/novedades');

  const RutaApp(this.path);

  final String path;
}
```

Los nombres del enum se usan como nombres de ruta. Deben ser únicos en todo el
router, incluso cuando los paths se organizan como rutas hijas.

### 3. Registrar las vistas en app_router.dart

Después de crear las dos vistas nuevas, el archivo completo
`lib/routing/app_router.dart` podría quedar así:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/compartidas/inicio/inicio_view.dart';
import '../ui/funcionario/inicio/inicio_funcionario_view.dart';
import '../ui/medico/inicio/inicio_medico_view.dart';
import '../ui/paciente/historia_clinica/historia_clinica_view.dart';
import '../ui/paciente/inicio/inicio_paciente_view.dart';
import '../ui/paciente/reservar_orden/reservar_orden_view.dart';
import '../ui/compartidas/novedades/novedades_view_model.dart';
import 'ruta_app.dart';
import 'rutas_roles.dart';

GoRouter crearAppRouter({String? ubicacionInicial}) {
  return GoRouter(
    initialLocation: ubicacionInicial,
    routes: [
      GoRoute(
        path: RutaApp.inicio.path,
        name: RutaApp.inicio.name,
        builder: (context, state) => const InicioView(),
      ),
      GoRoute(
        path: RutaApp.paciente.path,
        name: RutaApp.paciente.name,
        builder: (context, state) => const InicioPacienteView(),
        routes: [
          GoRoute(
            path: 'reservar-orden',
            name: RutaApp.pacienteReservarOrden.name,
            builder: (context, state) => const ReservarOrdenView(),
          ),
          GoRoute(
            path: 'historia-clinica',
            name: RutaApp.pacienteHistoriaClinica.name,
            builder: (context, state) => const HistoriaClinicaView(),
          ),
        ],
      ),
      GoRoute(
        path: RutaApp.medico.path,
        name: RutaApp.medico.name,
        builder: (context, state) => const InicioMedicoView(),
      ),
      GoRoute(
        path: RutaApp.funcionario.path,
        name: RutaApp.funcionario.name,
        builder: (context, state) => const InicioFuncionarioView(),
      ),
      crearRutasAdmin(NovedadesViewModel()),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Página no encontrada'),
              TextButton(
                onPressed: () => context.goNamed(RutaApp.inicio.name),
                child: const Text('Volver al inicio público'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
```

En este ejemplo, las rutas hijas tienen paths relativos:
`reservar-orden` se combina con `/paciente` para formar
`/paciente/reservar-orden`. No escribir el path completo del enum como
path relativo de la hija.

Estas rutas hijas colocan su pantalla sobre el inicio del paciente en el
Navigator. No insertan automáticamente el contenido dentro del `body` del
inicio ni comparten su barra. Cada vista define su propio `Scaffold`.
Si más adelante paciente necesita una barra persistente que envuelva varias
secciones, ya cuenta con un `ShellRoute` dentro de `rutas_roles.dart`, al igual
que los demás roles.

### 4. Conectar NavbarPaciente desde las vistas

En `lib/ui/paciente/inicio/inicio_paciente_view.dart` ya existen los imports
de `go_router`, `RutaApp` y `NavbarPaciente`.

Reemplazar:

```dart
appBar: const NavbarPaciente(),
```

por:

```dart
appBar: NavbarPaciente(
  seccionActual: SeccionPaciente.inicio,
  onSeleccionar: (seccion) {
    switch (seccion) {
      case SeccionPaciente.inicio:
        context.goNamed(RutaApp.paciente.name);
      case SeccionPaciente.reservarOrden:
        context.goNamed(RutaApp.pacienteReservarOrden.name);
      case SeccionPaciente.historiaClinica:
        context.goNamed(RutaApp.pacienteHistoriaClinica.name);
    }
  },
),
```

Ahora los botones tienen una acción y quedan habilitados.

Para usar esa barra también en las dos vistas nuevas, agregar estos imports
en cada archivo y reemplazar su `AppBar` por el bloque anterior:

```dart
import 'package:go_router/go_router.dart';

import '../../../routing/ruta_app.dart';
import '../componentes/navbar_paciente.dart';
```

Cambiar únicamente `seccionActual` según la pantalla:

| Vista | Valor de seccionActual |
| --- | --- |
| `InicioPacienteView` | `SeccionPaciente.inicio` |
| `ReservarOrdenView` | `SeccionPaciente.reservarOrden` |
| `HistoriaClinicaView` | `SeccionPaciente.historiaClinica` |

`seccionActual` marca visualmente la opción activa; no realiza la navegación.

### 5. Mantener la conexión de app.dart

`lib/app.dart` ya crea el router fuera de `build` y usa:

```dart
MaterialApp.router(
  title: 'mediSync',
  debugShowCheckedModeBanner: false,
  theme: AppTheme.claro,
  routerConfig: _router,
)
```

No hace falta modificarlo cada vez que se agrega un destino. Las nuevas rutas
se registran en `app_router.dart`. Mantener la creación de `_router` y su
liberación en `dispose`, como están en el archivo actual.

## Escenario 2: agregar una ruta más, «Mis reservas»

Este escenario parte del escenario 1 ya implementado. El objetivo es agregar
`/paciente/mis-reservas` y un botón en la barra.

### 1. Crear el archivo de la pantalla

Crear:

```text
lib/ui/paciente/mis_reservas/mis_reservas_view.dart
```

Usar la estructura de pantalla del escenario 1, cambiando:

- Clase: `MisReservasView`.
- Constructor: `const MisReservasView({super.key});`.
- Título: `Mis reservas`.

También se puede crear primero una pantalla temporal y completar su contenido
después.

### 2. Agregar el destino a RutaApp

En `lib/routing/ruta_app.dart`, agregar este valor junto a las otras rutas
de paciente, antes del punto y coma que cierra la lista:

```dart
pacienteMisReservas('/paciente/mis-reservas'),
```

### 3. Registrar el GoRoute

En `lib/routing/app_router.dart`, agregar el import:

```dart
import '../ui/paciente/mis_reservas/mis_reservas_view.dart';
```

Dentro de `routes` del `GoRoute` de paciente, junto a reservar orden e
historia clínica, agregar:

```dart
GoRoute(
  path: 'mis-reservas',
  name: RutaApp.pacienteMisReservas.name,
  builder: (context, state) => const MisReservasView(),
),
```

Con esto la URL ya tiene un destino registrado. Para mostrarlo en el menú,
continuar con los dos pasos siguientes.

### 4. Agregar la opción al menú

En `lib/ui/paciente/componentes/navbar_paciente.dart`, actualizar
`SeccionPaciente`:

```dart
enum SeccionPaciente {
  inicio('Inicio'),
  reservarOrden('Reservar orden'),
  historiaClinica('Historia clínica'),
  misReservas('Mis reservas');

  const SeccionPaciente(this.texto);

  final String texto;
}
```

La barra recorre `SeccionPaciente.values`, por lo que el botón aparece sin
agregar otro widget manualmente.

### 5. Conectar la selección y marcar la nueva pantalla

Agregar un caso al `switch` de `onSeleccionar` en las vistas que usan la
barra del paciente:

```dart
case SeccionPaciente.misReservas:
  context.goNamed(RutaApp.pacienteMisReservas.name);
```

En `MisReservasView`, usar la misma barra con los cuatro casos y:

```dart
seccionActual: SeccionPaciente.misReservas,
```

Si en el futuro se comparte esta navegación mediante un contenedor del rol,
el mapeo se actualizará en ese único lugar. Con las vistas independientes de
este ejemplo, hay que mantener consistentes los callbacks de todas ellas.

Si el destino solo se abre desde un botón dentro de una pantalla, no hace falta
agregarlo a `SeccionPaciente`: después del paso 3, ese botón puede llamar
directamente a `context.goNamed(RutaApp.pacienteMisReservas.name)`.

### 6. Verificar

Desde `Frontend/medisync/`, ejecutar:

```sh
flutter analyze
flutter test
```

Revisar y ampliar `test/routing/app_router_test.dart` para comprobar el nuevo
destino. Luego hacer un hot restart y comprobar:

1. Entrar al inicio público y pulsar Paciente.
2. Seleccionar Mis reservas y verificar el contenido y la opción activa.
3. Abrir directamente `/#/paciente/mis-reservas` y recargar el navegador.
4. Comprobar la navegación hacia las otras secciones y el historial del navegador.
5. Volver al inicio público.

## Semántica móvil: fachada de navegación y botón atrás

En el cliente móvil del paciente, navegación = fachada
(`irATabMovil`/`abrirPantallaMovil`); resets = `goNamed` directo. Si el
archivo es compartido web/móvil → `goNamed` (web) o `switch` por
`esClienteMovil` (el wizard de `rutas_roles.dart` ya es el patrón).

La fachada vive en `lib/routing/navegacion_movil.dart` y corrige el bug del
botón atrás de Android: con `goNamed`-solo el stack del shell quedaba con
una sola página y el pop subía al `Navigator` raíz (`SystemNavigator.pop()`
cerraba la app desde cualquier pestaña). El modelo que impone:

| Pieza | Comportamiento |
| --- | --- |
| Tabs (`irATabMovil`) | La tab RAÍZ (`RutaApp.paciente`, Inicio) resetea con `goNamed` (back en Inicio ⇒ cierra el app). El resto apila SIEMPRE sobre Inicio con la secuencia determinista `goNamed(paciente)` + `pushNamed(destino)`: la pila queda fija `[Inicio, tab]` ⇒ back desde cualquier pestaña → Inicio (M5.4). Re-tap de la tab activa = no-op estricto (conserva scroll/VM). |
| Adelante (`abrirPantallaMovil`) | Apila (`pushNamed`) mientras la pila visible esté por debajo de `nivelMaximoPilaMovil`; al llegar al tope reemplaza (`pushReplacementNamed`). |
| `apilar: true` | Excepciones con back-con-estado (apila SIEMPRE, sin consultar la cota): wizard→confirmación y el FAB de la pestaña Reservas→wizard (plan móvil 10, ETA 3). |
| Back | ≡ pop del stack del shell; llegado a Inicio, `canPop` es `false` y el próximo pop cierra la app, sin condicionales. |

`nivelMaximoPilaMovil` vale 2 (Inicio + 1 destino) y la medición única es
`_profundidadDePila` del mismo archivo (páginas visibles del shell; queda
congelada por el test de calibración M1.2). El `extra` viaja intacto
(wizard→confirmación y «recuperar password» del login).

### Pestaña «Reservas» y wizard fuera del tab bar (plan móvil 10, ETA 2)

Desde el plan móvil 10, el tab bar del paciente es
**Inicio · Reservas · Historia · Novedades · Perfil**:

| Pieza | Comportamiento |
| --- | --- |
| Ruta nueva | `RutaApp.pacienteReservas` (`/paciente/reservas`), registrada DENTRO del shell del paciente (patrón de la ruta de confirmación). En móvil monta `ReservasMovilView` con el repo COMPARTIDO del shell y el paciente de la sesión. |
| Solo móvil | La pestaña nueva es exclusiva del cliente móvil: en WEB `/paciente/reservas` redirige a `/paciente/reservas-vigentes` (helper puro `redirectReservasPaciente`; la cara escritorio sigue siendo `ReservasView` con el VM D10). |
| Pestaña | La 2ª pestaña pasa de «Reservar» a **«Reservas»** (icono `Icons.calendar_month`): muestra el LISTADO (RF-10/11 con filtros y cancelación RF-09), no el wizard. Crear reserva es la excepción, no la regla. |
| VM autónomo | `MisReservasMovilViewModel.autonomo` (`montar()`): UNA consulta `obtenerReservasPaciente` + segmentación F4 + contexto de nombres del MISMO repo (sin segunda carga del catálogo en recargas). El constructor semilla-based queda intacto (lo usa Historia Clínica; la hoja del portal murió en la ETA 4). |
| Wizard | `/paciente/reservar-orden` YA NO es pestaña, pero la ruta SIGUE existiendo como pantalla apilada del shell: el deep-link de la confirmación y el atajo «Reservar orden» del portal dependen de ella. El wizard (`pacienteReservarOrden`) y la confirmación (`pacienteReservaConfirmada`) resaltan «Reservas» en la barra (mapeo `destinoTab` del builder). |
| Cabecera | En la pestaña «Reservas» el shell repite título «Mis reservas» + subtítulo en la `CabeceraMovil` (mismo patrón que Historia Clínica y Mi perfil); la vista no trae encabezado propio. |

La pestaña es `RouteAware` con `observadorRutasApp` (igual que el portal):
al volver de un destino apilado (p. ej. del wizard con una reserva
confirmada) recarga su VM en `didPopNext`.

### Call sites migrados (referencia viva)

| Call site | Navegación |
| --- | --- |
| `ui/paciente/movil/componentes/barra_navegacion_inferior.dart` | Tabs → `irATabMovil`. |
| `ui/paciente/movil/inicio/inicio_paciente_movil_view.dart` | Atajo Reservar, Novedades (×2) e Historia → `abrirPantallaMovil`. «Mis reservas» → `irATabMovil` a la pestaña `pacienteReservas` (plan móvil 10, ETA 4 — la hoja modal murió). «Cerrar sesión» = reset `goNamed`. |
| `ui/paciente/movil/iniciar_sesion/iniciar_sesion_movil_view.dart` | «Recuperar password» (con `extra`) y «Crear cuenta» → `abrirPantallaMovil`. Éxito de login = reset `goNamed`. |
| `routing/rutas_roles.dart` (wizard móvil, `esClienteMovil`) | `alConfirmar` → `abrirPantallaMovil(..., apilar: true)`. |
| `routing/rutas_roles.dart` (FAB de la pestaña Reservas, ETA 3) | `seleccionarShellPaciente` → `abrirPantallaMovil(..., apilar: true)` (key `reservas-fab-crear`). |
| `ui/paciente/movil/confirmacion_reserva/confirmacion_reserva_movil_view.dart` | «Nueva Reserva» = reset+apilar `goNamed(paciente)` + `pushNamed(pacienteReservarOrden)` (pila `[Inicio, Wizard]`, plan móvil 10 ETA 4); «Ir al Inicio» = reset `goNamed(paciente)`. |

### La hoja «Mis reservas» ya no existe (plan móvil 10, ETA 4)

El acceso «Mis reservas» del grid del portal aterriza en la PESTAÑA
«Reservas» (`irATabMovil`, pila `[Inicio, Reservas]`, back → Inicio): ya no
abre ninguna hoja modal. Consecuencias vivas:

- El módulo de la hoja modal «Mis reservas» del inicio y su función de
  apertura fueron ELIMINADOS (sin punto de entrada, quedaron muertos); el
  cuerpo del listado sobrevive en
  `PanelReservas` (`ui/paciente/movil/reservas/panel_reservas.dart`),
  montado por la pestaña con el VM autónomo.
- El portal (`InicioPacienteMovilViewModel`) ya no pre-segmenta el
  historial para nadie: conservó SOLO el corte de próximas que alimenta
  «Tu próxima consulta» (`proximaConsulta`); los getters de listas
  completas (`reservasProximas`/`reservasPasadas`) se bajaron.
- El reset «Nueva Reserva» de la confirmación usa el patrón reset+apilar de
  la fachada (dos llamadas: `goNamed(paciente)` + `pushNamed(wizard)`): un
  `goNamed` directo a la ruta del wizard dejaría la pila `[Wizard]` sin
  Inicio y el back cerraría el app.

Fuera de alcance: la navbar de escritorio, `ReservarOrdenView` (web, usa
`pushNamed` propio del historial del navegador) y los shells web/admin: la
fachada es SOLO cliente móvil.

### Frescura del portal y de la pestaña + seguro de aceite

El portal y la pestaña «Reservas» de la fachada quedan vivos debajo del
destino apilado, así que ambos se recargan al recobrar visibilidad:
`observadorRutasApp` (`RouteObserver` montado como `observers` del
`GoRouter` en `app_router.dart`) + cada vista suscripta como `RouteAware`
(recarga su VM en `didPopNext`). La garantía de frescura de «lo reservado
aparece en el listado» (plan móvil 2 §2.7) pasa por ESA recarga — en el
portal para «Tu próxima consulta» y en la pestaña para el panel de
reservas (desde la ETA 4 del plan móvil 10, que eliminó la hoja).

El seguro contra regresiones es el test de aceite
(`test/routing/navegacion_movil_test.dart`): calibra el «peso base», congela
la cota, verifica back/canPop y recorre el tour
Inicio→Reservar→Historia→Reservar con back ×3. Si cambiás la semántica
móvil, actualizá primero ese test.

## Problemas frecuentes

| Síntoma | Qué revisar |
| --- | --- |
| Botones grises | La barra necesita un `onSeleccionar` con acciones. |
| Página no encontrada | El path debe estar registrado en `app_router.dart`. |
| No se encuentra el nombre de ruta | El `GoRoute.name` debe coincidir con el nombre usado por `goNamed`. |
| Error de import o clase inexistente | Crear la vista y comprobar el nombre de archivo, clase y constructor. |
| Se marca otra opción | Ajustar `seccionActual` en la vista visible. |
| Un botón nuevo aparece pero no navega | Agregar su caso al callback del menú. |

Para agregar autenticación más adelante, las redirecciones por sesión y rol
se configurarán en el router. El acceso temporal actual no asigna un rol
autenticado.

Referencia: [configuración oficial de go_router](https://pub.dev/documentation/go_router/latest/topics/Configuration-topic.html).
