/// Fachada de navegación del CLIENTE MÓVIL (plan «botón atrás — fachada
/// móvil con tope de profundidad — Opción A», §2): la puerta ÚNICA por la
/// que pasa la navegación no-reset de las vistas `*_movil*`.
///
/// ## El bug que corrige (contexto)
/// El back de Android cierra la app si el stack del shell móvil tiene UNA
/// sola página: con `goNamed`-solo el stack del shell siempre queda en 1
/// página, el pop no tiene adónde ir y sube al `Navigator` raíz ⇒
/// `SystemNavigator.pop()` (la app muere al apretar «atrás» desde
/// cualquier pestaña).
///
/// ## El modelo que esta fachada impone
/// - **Tabs** ([irATabMovil], [irATabMovilEn]): SOLO la tab RAÍZ
///   (`RutaApp.paciente`, Inicio del portal) es un top-level destination
///   de VERDAD — va con `goNamed` (reset limpio del shell a su peso base,
///   ver [_profundidadDePila]), y desde ahí el back de Android cierra la
///   app (es el ÚNICO punto donde eso es correcto). Las TABS NO-RAÍZ se
///   APILAN SIEMPRE sobre Inicio con la secuencia determinista
///   `goNamed(paciente)` + `pushNamed(destino)`: la pila del shell queda
///   exactamente `[Inicio, tab]` (aun viniendo de un `apilar: true` a
///   profundidad 3 ⇒ un tap de tab no deja huérfanos) — así el back desde
///   CUALQUIER tab aterriza en Inicio con la barra inferior persistiendo
///   por el shell (checklist M5.4 del plan). Si la pila ya muestra
///   `[Inicio, destino]` (re-tap de la tab activa), no navega: conserva
///   el estado del scroll/VM (fail-open: si la configuración no cuadra
///   EXACTAMENTE con ese par, navega normal).
/// - **Adelante** ([abrirPantallaMovil], [abrirPantallaMovilEn]) navega con
///   COTA de profundidad [nivelMaximoPilaMovil]: apila ([pushNamed])
///   mientras haya lugar y, al llegar al tope, REEMPLAZA el tope
///   ([pushReplacementNamed]) en lugar de apilar — la profundidad visible
///   jamás crece por encima de la cota.
/// - **Back ≡ pop**: desde un destino popea a lo que quedó debajo (una
///   tab queda SIEMPRE sobre Inicio por la fabricación de la sección
///   anterior, así que el recorrido de backs termina SIEMPRE en Inicio);
///   llegado a Inicio, `canPop()` es `false` ⇒ el próximo pop sube al
///   `Navigator` raíz ⇒ Android cierra la app. De regalo y sin un solo
///   `if (estoyEnInicio)`: la fabricación del stack es la que lo garantiza.
///
/// ## Regla «stop: solo cliente móvil»
/// Esta fachada es EXCLUSIVA del cliente móvil. La web comparte shells y
/// vistas con su propia semántica (`goNamed` directo; `pushNamed` propio de
/// `ReservarOrdenView`) y NO debe llamar nada de acá. Vistas compartidas
/// web/móvil navegan con `goNamed` (web) o con switch por `esClienteMovil`
/// (el wizard de `rutas_roles.dart` es el patrón de la casa).
///
/// ## Resets: fuera de la fachada
/// Los resets (éxito de login/registro, cerrar sesión, «Reservar otra» /
/// «Ir al inicio» de la confirmación) van SIEMPRE con `goNamed` DIRECTO
/// (`context.goNamed`), NO por esta fachada: son top-level destinations por
/// definición y son los que normalizan el stack. Pasarles la lógica
/// condicional de la cota no aporta nada — nada de lo que un reset abre
/// queda apilado.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'ruta_app.dart';

/// Tope del stack del shell móvil, expresado en PÁGINAS VISIBLES de la
/// ruta (misma unidad que [_profundidadDePila]): Inicio + 1 destino.
///
/// El wizard→confirmación y el FAB de la pestaña Reservas apilan por
/// encima de la cota INTENCIONALMENTE con [abrirPantallaMovil]
/// `apilar: true`:
/// - wizard→confirmación: el back tiene que devolver al wizard con su
///   estado (médico/fecha elegidos), y los botones de la confirmación son
///   resets (`goNamed`) que reapuntan la cota.
/// - FAB de Reservas→wizard (plan móvil 10, ETA 3): la pestaña ya deja la
///   pila en la cota (`[Inicio, Reservas]`); apilar la preserva debajo del
///   wizard para que el back vuelva a la pestaña con su estado
///   (filtros/solapa) en vez de reemplazarla.
///
/// La unidad queda igualada a la medición por calibración con test (plan
/// §2, regla 3): en el shell móvil Inicio solo mide **1** (peso base,
/// estado donde el back cierra el app) y el primer destino apilado mide
/// **2** (Inicio + 1: las tabs no-raíz quedan EXACTAMENTE acá, ver
/// [irATabMovilEn]) — ver el harness de
/// `test/routing/navegacion_movil_test.dart` (M1.2 del plan).
const int nivelMaximoPilaMovil = 2;

/// Pestaña de la barra inferior del shell móvil.
///
/// ## La regla (nueva; plan M5.4 — «Back desde cada tab → Inicio»)
/// - La tab RAÍZ (`RutaApp.paciente`, Inicio del portal) es el ÚNICO
///   top-level destination: va con `goNamed` (reset del shell a su peso
///   base) — desde ahí el back de Android DEBE cerrar el app (M5.4-2).
/// - Las tabs NO-RAÍZ se APILAN SIEMPRE sobre Inicio con la secuencia
///   determinista «reset + apilar»: `goNamed(paciente)` seguida
///   inmediatamente de `pushNamed(destino)` ⇒ la pila queda EXACTAMENTE
///   `[Inicio, tab]` ⇒ el back desde la pestaña SIEMPRE aterriza en
///   Inicio con la barra persistiendo por el shell (M5.4-1). Material
///   exigiría «back desde top-level destination → raíz»; acá eso se
///   reproduce fabricando la pila, no con condicionales en call sites.
///   La secuencia es también un GUARDIÁN de la cota: si se estaba en un
///   `apilar: true` a profundidad 3 (wizard→confirmación, o el FAB de
///   Reservas→wizard del plan móvil 10 ETA 3), el tap de tab
///   cae igual en `[Inicio, tab]` — no deja huérfanos por encima.
/// - NO-OP estricto: si la configuración ya muestra exactamente
///   `[Inicio, destino]` (re-tap de la tab activa), no navega — conserva
///   el estado del scroll/VM de la pestaña. La lectura se hace del
///   `routerDelegate.currentConfiguration` (ver
///   [_laPilaYaEsInicioConDestino]); fail-open: si algo no cuadra,
///   navega normal.
///
/// Matiz de URI (ya calibrado, no es un bug): tras el `goNamed(paciente)`
/// el URI del `routeInformationProvider` queda `/paciente` y el
/// `pushNamed` NO lo actualiza ⇒ tras un tap de tab no-raíz el URI
/// SIEMPRE refleja Inicio. El destino REAL se lee del
/// `currentConfiguration` (la ruta del último match imperativo); el URI
/// no es observable en móviles.
///
/// Nunca toca `extra`. [destino] es una pestaña de `SeccionPaciente`
/// (misma lista que marca `BarraNavegacionInferior`); si el call site es
/// un destino consumible (portal → pantalla de detalle), la función
/// correcta es [abrirPantallaMovil].
void irATabMovil(BuildContext context, RutaApp destino) =>
    irATabMovilEn(GoRouter.of(context), destino);

/// Análogo de [irATabMovil] sobre el [GoRouter] directo: variante para
/// call sites SIN `BuildContext` montado (ej. una vista que cierra un
/// modal/sheet: captura el router ANTES del pop y navega sobre ese
/// `router`).
///
/// Misma regla que documenta [irATabMovil]: la tab raíz `RutaApp.paciente`
/// va con `goNamed` puro (reset; back ⇒ cierra el app), el resto va con la
/// secuencia determinista `goNamed(paciente)` + `pushNamed(destino)`
/// («reset + apilar» ⇒ pila fija `[Inicio, tab]`, back ⇒ Inicio), con
/// no-op estricto si la pila ya es exactamente `[Inicio, destino]`.
///
/// El sufijo `En` es el que ya usa el repo para variantes sobre router
/// directo (helpers del shell en `rutas_roles.dart`).
void irATabMovilEn(GoRouter router, RutaApp destino) {
  // Tab RAÍZ (Inicio del portal): reset limpio — es LA regla de la
  // fachada y el ÚNICO lugar donde `if` discreta: en Inicio el back de
  // Android cierra el app (M5.4-2 del plan, comportamiento correcto).
  if (destino == RutaApp.paciente) {
    router.goNamed(destino.name);
    return;
  }

  // Re-tap de la tab ya activa: la pila ya es exactamente [Inicio,
  // destino] ⇒ no navegar (conserva el estado del scroll/VM).
  if (_laPilaYaEsInicioConDestino(router, destino)) return;

  // «Reset + apilar» determinista: Inicio SIEMPRE debajo y la tab SIEMPRE
  // encima ⇒ pila visible = [Inicio, tab] = 2 páginas (EN la cota
  // [nivelMaximoPilaMovil]) y el back desde la tab SIEMPRE cae en Inicio
  // (M5.4-1). Si venía de un apilar:true a profundidad 3, el reset la
  // descarta: ningún huérfano queda por encima de la tab.
  // Nota: el URI queda en `/paciente` tras el go (el pushNamed no lo
  // actualiza) — ver el matiz documentado en [irATabMovil].
  router
    ..goNamed(RutaApp.paciente.name)
    ..pushNamed(destino.name);
}

/// Lee del `currentConfiguration` si la pila del shell es EXACTAMENTE
/// `[Inicio, destino]` (la condición estricta del no-op de
/// [irATabMovilEn]): 2 páginas visibles, base `RutaApp.paciente` (el leaf
/// no-imperativo que fabricó el `goNamed`) y tope [destino].
///
/// La geometría es la calibrada en [_profundidadDePila] y congelada por
/// el test M1.2: dentro del shell, cada push agrega un
/// `ImperativeRouteMatch` a `ShellRouteMatch.matches`, así que la pila
/// visible es esa lista — primero el leaf de Inicio, último el match
/// imperativo de la tab (que expone la ruta apilada en su `route`).
/// Cualquier cosa que no calce EXACTAMENTE con ese par (profundidad ≠ 2,
/// base ≠ Inicio, o tope ≠ [destino], sin shell en el match) devuelve
/// `false` ⇒ [irATabMovilEn] navega normal (fail-open).
bool _laPilaYaEsInicioConDestino(GoRouter router, RutaApp destino) {
  final List<RouteMatchBase> matches =
      router.routerDelegate.currentConfiguration.matches;
  if (matches.isEmpty || matches.last is! ShellRouteMatch) return false;

  final List<RouteMatchBase> paginas =
      (matches.last as ShellRouteMatch).matches;
  if (paginas.length != 2) return false;
  final RouteMatchBase base = paginas.first; // el leaf de Inicio (no-imperativo)
  final RouteMatchBase tope = paginas.last; // el match imperativo de la tab
  return base is RouteMatch &&
      base.route.name == RutaApp.paciente.name &&
      tope is RouteMatch &&
      tope.route.name == destino.name;
}

/// Navegación «hacia adelante» dentro del shell móvil con COTA de
/// profundidad [nivelMaximoPilaMovil].
///
/// La regla ÚNICA del plan (§2) — el condicional vive SOLO acá, ningún
/// call site decide:
/// - `apilar: true` → SIEMPRE `pushNamed` (wizard→confirmación y FAB de la
///   pestaña Reservas→wizard, plan móvil 10 ETA 3; salen de la cota a
///   propósito para que el back devuelva con el estado preservado).
/// - si no: si la pila visible (`_profundidadDePila`) ya está en la cota
///   (una tab no-raíz YA deja la pila en `[Inicio, tab]` = 2 = cota),
///   REEMPLAZA el tope con `pushReplacementNamed` — la profundidad no
///   crece y el próximo back va directo a la BASE de la pila (Inicio
///   cuando se partió de una tab; la pestaña de origen no sobrevive
///   porque estaba SOLO en el tope); si todavía hay lugar, `pushNamed`
///   normal.
///
/// [extra] viaja INTACTO en ambas ramas (param `extra:` de
/// `pushNamed`/`pushReplacementNamed`; lo consumen el wizard→confirmación
/// y el «recuperar password» del login, M3.2): el builder lo lee de
/// `state.extra`, igual que hoy. [destino] es una ruta dentro del shell
/// (o de la pila auth, en las pantallas de login) — de acá siempre sale
/// una pila de máximo [nivelMaximoPilaMovil] páginas visibles, salvo el
/// caso explícito `apilar: true`.
void abrirPantallaMovil(
  BuildContext context,
  RutaApp destino, {
  Object? extra,
  bool apilar = false,
}) => abrirPantallaMovilEn(
  GoRouter.of(context),
  destino,
  extra: extra,
  apilar: apilar,
);

/// Análogo de [abrirPantallaMovil] sobre el [GoRouter] directo: variante
/// para call sites sin `BuildContext` montado (una vista que cierra un
/// modal/sheet captura el router antes del pop), con la MISMA regla de
/// cota que documenta [abrirPantallaMovil].
void abrirPantallaMovilEn(
  GoRouter router,
  RutaApp destino, {
  Object? extra,
  bool apilar = false,
}) {
  // `apilar` (wizard→confirmación y FAB de Reservas→wizard, plan móvil 10
  // ETA 3) NO consulta la cota: apila SIEMPRE — es la excepción del
  // modelo (plan §2, regla 2) y la cota la reapuntan los resets.
  if (apilar) {
    router.pushNamed(destino.name, extra: extra);
    return;
  }

  // En el tope: reemplazo (la profundidad visible no crece y el próximo
  // back sigue yendo a la pestaña de origen). Debajo del tope: push
  // normal (back → lo último que se abrió).
  if (_profundidadDePila(router) >= nivelMaximoPilaMovil) {
    router.pushReplacementNamed(destino.name, extra: extra);
  } else {
    router.pushNamed(destino.name, extra: extra);
  }
}

/// Medición ÚNICA de la profundidad de la pila del shell móvil — TODO el
/// resto del archivo compara contra acá, y ninguna otra función del repo
/// lee `routerDelegate.currentConfiguration` para decidir navegación.
///
/// ## Unidad: PÁGINAS VISIBLES (misma que [nivelMaximoPilaMovil])
/// Devuelve cuántas páginas tiene el Navigator VISIBLE del shell, que es
/// lo que el back consume:
/// - tab sola (Inicio visible) → **1**.
/// - tab + 1 destino apilado (`abrirPantallaMovil` sin `apilar`) → **2**,
///   es decir EN la cota ([nivelMaximoPilaMovil]) ⇒ próximo abrir
///   REEMPLAZA.
/// - tab + 2 apilados (`apilar: true` — wizard→confirmación, o el FAB de
///   la pestaña Reservas→wizard, plan móvil 10 ETA 3) → **3** (sobre
///   la cota; el apilar no la consulta y el back la destapa de a un pop).
///
/// ## Calibración — por qué NO se usa `currentConfiguration.length` a lo
/// pelado (M1.2 del plan; medido con el harness real del shell)
/// El boceto del plan medía `routerDelegate.currentConfiguration.length`,
/// pero con la geometría real del router ese número NO existe ni serviría:
/// - `RouteMatchList` ni siquiera expone `length` como getter público — lo
///   que existe es `.matches` (la lista de matches del TOP-LEVEL).
/// - El shell móvil se monta vía `ShellRoute` (`crearRutasPaciente` en
///   `rutas_roles.dart`). Matcheada una tab, ese top-level es
///   `[ShellRouteMatch[leaf]]`: **1** solo match (el shell, con el leaf de
///   la pestaña adentro) — en total **2** matches en el árbol completo
///   («peso base» crudo de una tab).
/// - Un `pushNamed` a una ruta DENTRO del mismo shell REEMPLAZA el
///   `ShellRouteMatch` top-level por una COPIA con los sub-matches
///   (`ShellRouteMatch[leaf, ImperativeRouteMatch]`, sucesivamente
///   extendida por cada push): el CONTADOR del top-level queda constante
///   para siempre mientras se navegue dentro del shell — la cota nunca se
///   activaría y ningún reemplazo sería posible con esa medición. Lo que
///   sí crece 1:1 con cada página es `ShellRouteMatch.matches`, el stack
///   del Navigator del shell (exactamente el que consume el back).
///
/// Valores concretos medidos por el test M1.2
/// (`test/routing/navegacion_movil_test.dart`, caso «peso base»):
/// - Tab sola: top-level `matches.length` == 1; árbol completo == 2;
///   `ShellRouteMatch.matches.length` == 1 (⇒ [nivelMaximoPilaMovil] = 2
///   páginas visibles equivale a árbol completo = 3).
/// - Tab + 1 destino: `ShellRouteMatch.matches.length` == 2.
/// - Tab + 2 apilados: `ShellRouteMatch.matches.length` == 3.
///
/// Sin shell en el match (rutas auth top-level — `iniciarSesion`,
/// `registrarse`, `recuperarPassword` se registran FUERA del portal en
/// `crearAppRouter`), el top-level `matches.length` SÍ es 1:1 páginas
/// visibles y `pushNamed`/`pushReplacementNamed` lo mueve en la misma
/// unidad, así que el devolver «páginas visibles» es correcto para TODO el
/// alcance de la fachada.
///
/// Esos valores quedan congelados por el test M1.2: si go_router cambia
/// la forma del `ShellRouteMatch` en un upgrade (o la geometría del shell
/// migrara de `ShellRoute` a otro montaje), el test ROMPE y la calibración
/// se rehace acá — nunca «a ojo».
int _profundidadDePila(GoRouter router) {
  final List<RouteMatchBase> matches =
      router.routerDelegate.currentConfiguration.matches;

  // Peek del match visible: con shell ⇒ la pila es la del Navigator del
  // shell; sin shell (rutas auth top-level) ⇒ el top-level ya ES la pila.
  final RouteMatchBase ultimo = matches.last;
  if (ultimo is ShellRouteMatch) return ultimo.matches.length;
  return matches.length;
}

/// Observador de rutas (`PageRoute`) de la app para `RouteAware`: TODO
/// GoRouter de la app lo monta en su lista `observers` (el GoRouter root de
/// `crearAppRouter` lo propaga al Navigator top-level y al de cada shell) y
/// los Estados que se suscriben con él reciben `didPopNext` cuando su route
/// recobra visibilidad tras un pop sobre él.
///
/// ## Para qué sirve (decisión (a) del gap M2-M4, plan móvil 2 §2.7)
/// Con la fachada, portal→destino es `pushNamed` ⇒ el portal (`InicioPacienteMovilView`)
/// queda VIVO debajo (offstage) y su VM ya cargó el snapshot de reservas en
/// `initState`. Al recobrar visibilidad — back a Inicio, o el reset
/// `goNamed(paciente.name)` de los botones «Ir al Inicio»/«Reservar otra» de
/// la confirmación (el page-diff del Navigator del shell REUTILIZA la página
/// base sin re-montar) — la página del portal no vuelve a montarse y las
/// vistas con este problema leen datos viejos. Con el observador, esas
/// vistas se recargan en `didPopNext`: la garantía §2.7 («lo reservado
/// aparece en Mis reservas del portal») vuelve a pasar POR RECARGA, no por
/// el artefacto del re-monte que había antes de la fachada.
final observadorRutasApp = RouteObserver<PageRoute<void>>();
