# Navegación de administrador

Administrador comparte un `Scaffold` y una `NavbarAdmin` mediante `ShellRoute`.
Las pantallas de contenido no tienen barra ni `Scaffold` propios. El inicio
muestra los módulos disponibles como tarjetas.
El listado de especialidades carga el catálogo del backend, permite buscar y
filtrar por requisito de pase previo, ordenar por nombre o requisito de pase en
sentido ascendente o descendente, y guarda cada cambio con confirmación.
El listado de consultorios carga el catálogo paginado del backend con el token
de sesión y permite filtrar por piso, ID y número, además de ordenar por esos
campos en sentido ascendente o descendente.
El listado de usuarios carga el catálogo paginado del backend con el token de
sesión, permite combinar filtros por género, nombre, cédula y tipo de usuario,
y ordena por apellido, nombre, cédula, género o tipo en ambos sentidos.
Desde cada tarjeta se puede solicitar la baja con confirmación. Se conserva la
regla RN-09 del backend: si existe historial se desactiva la cuenta; sin
historial, el backend elimina físicamente el registro y sus datos asociados.
La sección Estadísticas muestra la cantidad de reservas no canceladas por mes.
Permite consultar un mes puntual o un período de meses, incluso entre años;
el backend expone actualmente esta estadística mensual (con cero para meses
sin reservas).
Las demás pantallas aún pueden mostrar su título, descripción y el mensaje
«Pantalla en construcción».

La barra alinea las opciones junto a mediSync: Inicio, Altas, Especialidades,
Usuarios, Consultorios, Estadísticas y Novedades. Altas despliega Pacientes,
Usuarios, Especialidades y Consultorios. El grupo y la opción activa se marcan
según la URL. En anchos menores, las opciones se agrupan en el menú compacto.
A la derecha aparecen el nombre y el botón «Cerrar sesión».

Por ahora el nombre es `admin`. En `navegacion/admin_shell.dart`, el comentario
TODO junto a `nombreUsuario` señala dónde colocar el nombre obtenido del usuario.
El cierre vuelve al inicio público; cuando exista autenticación real, se debe
cerrar esa sesión en el callback `onCerrarSesion` antes de navegar.

| Pantalla | Path |
| --- | --- |
| Inicio | `/administrador` |
| Alta de Consultorios | `/administrador/alta-consultorios` |
| Alta de Especialidades Médicas | `/administrador/alta-especialidades` |
| Alta de Pacientes | `/administrador/alta-pacientes` |
| Alta de Usuarios | `/administrador/alta-usuarios` |
| Listado de Especialidades Médicas | `/administrador/listado-especialidades` |
| Listado de Usuarios | `/administrador/listado-usuarios` |
| Listado de Consultorios | `/administrador/listado-consultorios` |
| Estadísticas | `/administrador/estadisticas` |
| Ver novedades | `/administrador/novedades` |

La estrategia web sigue usando `#`, por ejemplo
`http://localhost:PUERTO/#/administrador/alta-usuarios`.

## Qué pasa al seleccionar una sección

1. La tarjeta o el menú llama a `context.goNamed(seccion.ruta.name)`.
2. `lib/routing/rutas_roles.dart` resuelve la URL y construye la vista.
3. `AdminShell` recibe la sección resuelta por el router y marca el menú.
4. Las páginas `NoTransitionPage` reemplazan el contenido sin animaciones.

La URL es la fuente de la sección seleccionada. No hay un índice local que se
pueda desincronizar al usar Atrás, Adelante o abrir una URL directamente.
Las secciones son rutas hermanas: al cambiar de sección se desmonta la anterior
y se descarta su estado local. Al volver se crea de nuevo y su desplazamiento
empieza en cero. No se usan `IndexedStack`, ramas persistentes, restauración ni
cachés de vistas. El historial conserva destinos, no formularios abiertos.
Al implementar formularios, sus controladores y ViewModels deben pertenecer al
contenido de la sección y liberarse al desmontarlo; no guardarlos en el shell.

En el POC, `setState` cambia el índice y vuelve a ejecutar el `build` de
`HomePage`. Aquí el router realiza la selección para conservar el historial
web; el principio de barra compartida y contenido separado es el mismo.
Ser stateless por sí solo no garantiza mejor rendimiento: los cambios inmediatos
se obtienen quitando las transiciones de las rutas administrativas.

## Archivos principales

- `navegacion/seccion_admin.dart`: títulos, descripciones, iconos y destinos.
- `navegacion/admin_shell.dart`: barra compartida y regreso al inicio público.
- `inicio/inicio_admin_view.dart`: tarjetas de acceso a los módulos.
- `componentes_admin/seccion_admin_view.dart`: presentación mínima compartida.
- `lib/routing/rutas_roles.dart`: registro de vistas y páginas sin transición para todos los roles.
- `previews.dart`: vistas previas interactivas para móvil y escritorio.

Para agregar un módulo: definir su destino en `RutaApp`, agregar su metadata a
`SeccionAdmin`, crear la vista stateless y agregar el caso de `_vistaAdmin` en
`rutas_roles.dart`. La tarjeta aparece automáticamente. En `NavbarAdmin`,
agregar la opción a `_altas` si es un alta o a `_opciones` si es un acceso directo.

## Verificación

Desde `Frontend/medisync`:

```sh
flutter analyze
flutter test
flutter run -d chrome
```

Entrar desde «Acceso temporal por rol → Administrador». Comprobar tarjetas y
menú, recorrer varias secciones, usar Atrás y Adelante y recargar una URL de
módulo. En pantallas angostas o con texto ampliado, un botón a la izquierda
abre la navegación con el mismo submenú Altas. En escritorio, las opciones
aparecen en una fila junto al logo. Las pruebas cubren anchos de
320 y 1280 px, URLs directas, transiciones de duración cero, continuidad de la
barra, descarte de la vista anterior y reinicio del desplazamiento.

El inicio público, sus ventanas de inicio de sesión y registro, y la navegación
de los otros roles conservan su comportamiento. El acceso por rol sigue siendo
temporal, sin autenticación real.
