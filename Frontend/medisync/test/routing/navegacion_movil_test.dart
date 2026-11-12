import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/routing/navegacion_movil.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';

/// Test de la fachada móvil (`lib/routing/navegacion_movil.dart`, M1.2 +
/// M1.3 del plan «botón atrás — fachada móvil con tope de profundidad —
/// Opción A»).
///
/// El harness usa un `GoRouter` REAL (no mock) moldeado como el shell real
/// de `crearRutasPaciente` (`rutas_roles.dart`): `ShellRoute` con builder
/// que instancia un shell dummy EQUIVALENTE EN ESTRUCTURA al
/// `ShellPacienteMovil` real (encabezado del shell sobre un
/// `Container(child: subvistas)`) + sub-`GoRoute`, con NOMBRES y PATHS
/// reales de `RutaApp` para que la fachada navegue igual que en el app:
///
/// - **Tabs** (van SOLO por [irATabMovil], modelo M5.4): `paciente`
///   (inicio / portal — la tab RAÍZ, que resetea con `goNamed`) y
///   `pacienteReservas` / `pacienteReservarOrden` / `pacienteNovedades`
///   (tabs no-raíz, que la fachada SIEMPRE deja como `[Inicio, tab]`
///   mediante reset+push). Plan móvil 10 (ETA 2): la 2ª pestaña del shell
///   real pasó de «Reservar» a «Reservas» (`pacienteReservas`) — el wizard
///   quedó como pantalla apilada, pero SU RUTA sigue existiendo y la
///   fachada la sigue abriendo como destino consumible (deep-link,
///   atajo del portal); el harness la mantiene como ruta del shell.
/// - **Destinos consumibles** (van SOLO por [abrirPantallaMovil], cota):
///   `pacienteHistoriaClinica` y `pacienteReservaConfirmada` — el segundo
///   es el «wizard → confirmación» del caso real (`apilar: true`).
///
/// El back de Android se simula con `tester.binding.handlePopRoute()`
/// (go_router intercepta el pop). La CALIBRACIÓN del «peso base» queda
/// congelada en el primer test (regla M1.2 del plan: nada se asume a ojo).
void main() {
  // Extras vistos por los builders de los destinos consumibles: cada
  // navegación que los alcanza agrega el `state.extra` renderizado. El
  // test del extra (push / pushReplacement / apilar) consume esta
  // contabilidad.
  final List<String> extrasVistosPorVista = [];

  /// Cantidad de matches del ÁRBOL completo de la configuración (shell +
  /// leaves + matches imperativos): es el «valor crudo» que el boceto del
  /// plan contaba con `currentConfiguration.length` y que la calibración
  /// de M1.2 descartó como unidad (un push DENTRO del shell no agranda el
  /// top-level — ver el docstring de `_profundidadDePila`). Acá se aguarda
  /// el número de la calibración; NO es la unidad de la cota.
  int matchesDelArbol(GoRouter router) {
    final List<RouteMatchBase> matches =
        router.routerDelegate.currentConfiguration.matches;
    return matches.fold<int>(
      0,
      (total, match) => match is ShellRouteMatch
          ? total + 1 + match.matches.length
          : total + 1,
    );
  }

  /// El match del shell dentro de la configuración actual (el shell real
  /// se monta igual: `ShellRoute` con builder en `rutas_roles.dart`).
  ShellRouteMatch matchDelShell(GoRouter router) =>
      router.routerDelegate.currentConfiguration.matches
          .whereType<ShellRouteMatch>()
          .single;

  /// PÁGINAS VISIBLES del shell (`ShellRouteMatch.matches.length`): la
  /// MISMA unidad que `_profundidadDePila` ([nivelMaximoPilaMovil]) — es
  /// el espejo del helper de la fachada; si divergieran, los tests del
  /// reemplazo romperían y la calibración se rehace.
  int paginasVisiblesDelShell(GoRouter router) =>
      matchDelShell(router).matches.length;

  /// Nombre de la ruta ACTIVA (el LEAF del match actual, a través de los
  /// shells): A DIFERENCIA del URI del provider, acá sí cuentan los
  /// matches imperativos (`routeInformationProvider.value.uri` solo
  /// refleja el match no-imperativo — tras un pushNamed sigue siéndo la
  /// tab base). Con esto se asiente «dónde estoy» en estados apilados.
  String? nombreRutaActiva(GoRouter router) =>
      router.routerDelegate.currentConfiguration.last.route.name;

  /// `GoRouter` de prueba con la GEOMETRÍA del shell real.
  GoRouter routerPrueba() {
    // Contabilidad de extras en cero por router de prueba (la lista
    // compartida es estado del test, no del router).
    extrasVistosPorVista.clear();
    return GoRouter(
      initialLocation: RutaApp.paciente.path,
      routes: [
        ShellRoute(
          builder: (context, state, nav) => Scaffold(
            body: Column(
              children: [
                // Marcador del shell (acá iría `ShellPacienteMovil` con su
                // barra inferior; el dummy es equivalente en estructura:
                // shell hermano de la sub-, como el montaje real del
                // builder con `Container`).
                const Text('SHELL PACIENTE (prueba)'),
                Expanded(
                  child: Container(
                    color: Colors.black12,
                    child: nav,
                  ),
                ),
              ],
            ),
          ),
          routes: [
            // ---- Las 4 pestañas (taps SOLO por irATabMovil) ----
            GoRoute(
              path: RutaApp.paciente.path,
              name: RutaApp.paciente.name,
              builder: (context, state) => const Text('PORTAL'),
            ),
            // Plan móvil 10 (ETA 2): la 2ª pestaña del shell real es
            // «Reservas» (`pacienteReservas`, el listado).
            GoRoute(
              path: RutaApp.pacienteReservas.path,
              name: RutaApp.pacienteReservas.name,
              builder: (context, state) => const Text('RESERVAS (listado)'),
            ),
            GoRoute(
              path: RutaApp.pacienteReservarOrden.path,
              name: RutaApp.pacienteReservarOrden.name,
              builder: (context, state) => const Text('RESERVA (wizard)'),
            ),
            GoRoute(
              path: RutaApp.pacienteNovedades.path,
              name: RutaApp.pacienteNovedades.name,
              builder: (context, state) => const Text('NOVEDADES'),
            ),
            // ---- Destinos consumibles (van por abrirPantallaMovil) ----
            GoRoute(
              path: RutaApp.pacienteHistoriaClinica.path,
              name: RutaApp.pacienteHistoriaClinica.name,
              builder: (context, state) {
                final String titulo = 'HISTORIA ← ${state.extra}';
                extrasVistosPorVista.add(titulo);
                return Text(titulo);
              },
            ),
            GoRoute(
              path: RutaApp.pacienteReservaConfirmada.path,
              name: RutaApp.pacienteReservaConfirmada.name,
              builder: (context, state) {
                final String titulo = 'CONFIRMADA ← ${state.extra}';
                extrasVistosPorVista.add(titulo);
                return Text(titulo);
              },
            ),
          ],
        ),
      ],
    );
  }

  /// Arma el app de prueba (`MaterialApp.router`, estilo de los tests de
  /// routing del repo — el shell real también corre bajo `AppTheme.claro`).
  Future<void> bombearApp(WidgetTester tester, GoRouter router) async {
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  /// Toma un `BuildContext` montado sobre la pantalla visible (el
  /// elemento del Text [marcador]) y navega con la VARIANTE BuildContext
  /// de la fachada — así cada test principal cubre también el
  /// `GoRouter.of(context)` (no solo las variantes `En` sobre el router).
  void irTabPorContexto({
    required String marcador,
    required RutaApp destino,
    required WidgetTester tester,
  }) => irATabMovil(tester.element(find.text(marcador)), destino);

  void abrirPorContexto(
    WidgetTester tester,
    String marcador,
    RutaApp destino, {
    Object? extra,
    bool apilar = false,
  }) => abrirPantallaMovil(
    tester.element(find.text(marcador)),
    destino,
    extra: extra,
    apilar: apilar,
  );

  /// Simula el back de Android: go_router intercepta el pop del sistema.
  Future<void> backAndroid(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Aserción de aceite (M5.3): la profundidad medida NUNCA supera la cota
  /// de la fachada. [exacta] congela además el valor esperado del tramo
  /// recorrido (1 en una tab, 2 con un destino apilado).
  void expectProfundidadEnCota(GoRouter router, {int? exacta}) {
    final int profundidad = paginasVisiblesDelShell(router);
    expect(
      profundidad,
      lessThanOrEqualTo(nivelMaximoPilaMovil),
      reason: 'la fachada móvil promete que el stack NUNCA supera '
          'nivelMaximoPilaMovil=$nivelMaximoPilaMovil páginas visibles; '
          'se midió $profundidad',
    );
    if (exacta != null) {
      expect(
        profundidad,
        equals(exacta),
        reason: 'profundidad esperada para este tramo del tour: $exacta',
      );
    }
  }

  testWidgets(
    'calibración (M1.2): «peso base» medido sobre la UBICACIÓN INICIAL (tab '
    'Inicio, sin tap de tab)',
    (tester) async {
      // Congela los números crudos que la calibración de
      // `_profundidadDePila` declara en su docstring, junto con la UNIDAD
      // acordada (páginas visibles del shell). La medición es sobre la
      // UBICACIÓN INICIAL del harness: `initialLocation` ya ES la tab
      // Inicio (`RutaApp.paciente`), así que el estado arranca en el peso
      // base de la tab raíz = 1 página visible; el primer apilado pasa a
      // 2 == [nivelMaximoPilaMovil] (Inicio + 1).
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // Valor crudo MEDIDO en el top-level: 1 (un único ShellRouteMatch).
      expect(
        router.routerDelegate.currentConfiguration.matches.length,
        equals(1),
        reason: 'top-level de la configuración en una tab: un solo match '
            '(el ShellRouteMatch); un push DENTRO del shell NO agranda '
            'este contador, así que acá NUNCA se puede medir la cota',
      );
      // Peso base crudo del árbol completo: 2 (shell + leaf de la tab).
      expect(
        matchesDelArbol(router),
        equals(2),
        reason: 'peso base crudo de una tab: 2 matches de árbol '
            '(documentado en la calibración del helper); el primer '
            'apilado lo llevaría a 3, pero la cota NO se compara contra '
            'esta unidad',
      );
      // Unidad de comparación real (la que devuelve `_profundidadDePila`):
      // páginas visibles del Navigator del shell.
      expect(
        paginasVisiblesDelShell(router),
        equals(1),
        reason: 'una tab en el Navigator del shell: 1 página visible — '
            'estado base de la cota; al llegar a 2, abrirPantallaMovil '
            'REEMPLAZA en lugar de apilar',
      );
      // La ruta activa es la tab inicial; la pantalla muestra el portal
      // dentro del shell.
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(find.text('SHELL PACIENTE (prueba)'), findsOneWidget);
    },
  );

  testWidgets(
    'M1.2: taps repetidos entre tabs (t2 → re-tap t2 → t3 → Inicio) — la '
    'pila queda fija [Inicio, tab] y el back desde la tab cae en Inicio',
    (tester) async {
      // Modelo M5.4 de la fachada: la tab Inicio (raíz) ES el único
      // top-level destination (reset con goNamed ⇒ 1 página); el resto de
      // las tabs se APILA sobre Inicio con la secuencia determinista
      // reset+push ⇒ la pila visible queda exactamente [Inicio, tab] = 2.
      // El INVARIANTE protegido no cambia: la pila NUNCA supera la cota y
      // no crece por re-taps (el re-tap de la tab activa es no-op
      // estricto). El back desde cualquier tab no-raíz aterriza en Inicio
      // (canPop true ⇒ NO cierra el app) — M5.4-1 del plan.
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // Peso base inicial: la tab Inicio (raíz) mide 1 página visible y
      // el URI del provider coincide (nadie apiló todavía).
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(1));
      expect(
        tester.element(find.text('PORTAL')).canPop(),
        isFalse,
        reason: 'tab RAÍZ: el back de Android cierra el app (M5.4-2)',
      );

      // Inicio → t2 (tab no-raíz, POR LA FACHADA con la variante
      // BuildContext — call site típico de la barra inferior): queda
      // [Inicio, t2] = 2 páginas visibles. El URI del provider NO cambia
      // (el goNamed lo dejó en /paciente y el pushNamed no lo toca); el
      // destino REAL se lee del currentConfiguration.
      irTabPorContexto(
        marcador: 'PORTAL',
        destino: RutaApp.pacienteReservarOrden,
        tester: tester,
      );
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.pacienteReservarOrden.name);
      expect(paginasVisiblesDelShell(router), equals(2));
      expect(
        tester.element(find.text('RESERVA (wizard)')).canPop(),
        isTrue,
        reason: 'tab no-raíz: SIEMPRE queda [Inicio, tab] ⇒ canPop true: '
            'el back desanda hacia Inicio, NO cierra el app (M5.4-1)',
      );

      // Re-tap de la MISMA tab (t2) desde la tab activa: no-op estricto —
      // la pila ya es exactamente [Inicio, t2]; el estado se conserva.
      irTabPorContexto(
        marcador: 'RESERVA (wizard)',
        destino: RutaApp.pacienteReservarOrden,
        tester: tester,
      );
      await tester.pumpAndSettle();
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(2));
      expect(matchesDelArbol(router), equals(3),
          reason: 'no-op: ni un match nuevo en el árbol (sigue [Inicio, t2])');

      // t2 → t3: reset+push de nuevo ⇒ [Inicio, t3] = 2, la pila NO crece
      // con el recorrido de tabs (sin crecimiento por acumulación).
      irTabPorContexto(
        marcador: 'RESERVA (wizard)',
        destino: RutaApp.pacienteNovedades,
        tester: tester,
      );
      await tester.pumpAndSettle();
      expect(find.text('NOVEDADES'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.pacienteNovedades.name);
      expect(paginasVisiblesDelShell(router), equals(2));

      // Back de Android desde la tab t3: aterriza en INICIO (no es un
      // SystemNavigator.delegación pop), el shell conserva la barra (el
      // árbol vuelve al peso base de la tab raíz) y canPop pasa a false.
      await backAndroid(tester);
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(find.text('NOVEDADES'), findsNothing);
      expect(nombreRutaActiva(router), RutaApp.paciente.name);
      expect(paginasVisiblesDelShell(router), equals(1));
      expect(matchesDelArbol(router), equals(2));
      expect(
        tester.element(find.text('PORTAL')).canPop(),
        isFalse,
        reason: 'de vuelta en la tab raíz, el próximo pop cierra el app — '
            'la condición base reaparece sola',
      );
    },
  );

  testWidgets(
    'M1.2: abrir apila hasta el tope y el siguiente abrir REEMPLAZA — el '
    'back vuelve a la TAB, no al primer destino',
    (tester) async {
      // Portal (cota en 1 página visible =Inicio) → abrirPantallaMovil:
      // quedaba 1 lugar libre en la cota, va con pushNamed (profundidad =
      // peso base + 1). Desde el destino, otro abrir SIN apilar ya está
      // EN la cota (Inicio + 1 destino puesto) ⇒ pushReplacementNamed: la
      // profundidad no crece, la pantalla muestra el SEGUNDO destino y el
      // back vuelve directo a la TAB (el primer destino fue destruido).
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // Portal → destino 1 (push: había lugar en la cota).
      abrirPorContexto(tester, 'PORTAL', RutaApp.pacienteHistoriaClinica);
      await tester.pumpAndSettle();
      expect(find.text('HISTORIA ← null'), findsOneWidget);
      expect(
        nombreRutaActiva(router),
        RutaApp.pacienteHistoriaClinica.name,
        reason: 'en push el URI del provider NO cambia (solo refleja el '
            'match no-imperativo); la ruta activa sí es la del destino',
      );
      expect(paginasVisiblesDelShell(router), equals(2));
      // El portal sigue vivo DEBAJO del destino (el back tiene adónde
      // ir): montado pero OFFSTAGE (lo tapa el destino con página opaca,
      // así que el finder default lo saltea) — el shell persiste alrededor.
      expect(
        find.text('PORTAL', skipOffstage: false),
        findsOneWidget,
      );

      // Segundo abrir desde el destino, por la variante BuildContext (el
      // contexto viene de la página APILADA: cubre GoRouter.of ahí, no
      // solo dentro del portal) — REEMPLAZA, no apila.
      abrirPorContexto(
        tester,
        'HISTORIA ← null',
        RutaApp.pacienteReservaConfirmada,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('CONFIRMADA ← null'),
        findsOneWidget,
        reason: 'la pantalla es el SEGUNDO destino: el tope reemplazado '
            'queda montado sobre la tab del portal',
      );
      expect(find.text('HISTORIA ← null'), findsNothing);
      expect(
        paginasVisiblesDelShell(router),
        equals(2),
        reason: 'la profundidad NO crece con el segundo abrir: se '
            'reemplazó el tope en lugar de apilar',
      );

      // Back (pop del Navigator del shell): vuelve a la TAB de origen, NO
      // al primer destino — el pushReplacement destruyó la pila intermedia.
      await backAndroid(tester);
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(find.text('CONFIRMADA ← null'), findsNothing);
      expect(find.text('HISTORIA ← null'), findsNothing);
      expect(paginasVisiblesDelShell(router), equals(1));
    },
  );

  testWidgets(
    'M1.2: abrir con apilar:true sale de la cota a propósito — la '
    'profundidad CRECE y el back desanda cronométricamente',
    (tester) async {
      // Wizard → confirmación en el caso REAL: el wizard se abrió por el
      // portal (push ⇒ Inicio + wizard) y la confirmación debe APILAR
      // SIEMPRE (apilar:true ni consulta la cota) para que el back
      // devuelva al wizard CON SU ESTADO (médico/fecha elegidos). Se
      // llega a 3 páginas visibles (sobre la cota) y los pops normales
      // desandan de a una.
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // Portal → wizard (push normal de abrirPantallaMovil: 2 visibles).
      abrirPorContexto(tester, 'PORTAL', RutaApp.pacienteHistoriaClinica);
      await tester.pumpAndSettle();
      expect(find.text('HISTORIA ← null'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(2));

      // Wizard → confirmación con apilar: true (la única excepción
      // registrada del plan, §2 regla 2): profundidad 3, ENCIMA de la
      // cota.
      abrirPorContexto(
        tester,
        'HISTORIA ← null',
        RutaApp.pacienteReservaConfirmada,
        apilar: true,
      );
      await tester.pumpAndSettle();
      expect(find.text('CONFIRMADA ← null'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(3));

      // Back desde la confirmación: vuelve al wizard (nada fue
      // reemplazado: el apilar es pushNamed puro).
      await backAndroid(tester);
      expect(
        nombreRutaActiva(router),
        RutaApp.pacienteHistoriaClinica.name,
        reason: 'el pop desanda al wizard destino — con el URI del '
            'provider pasa lo mismo que en el push (solo no-imperativo)',
      );
      expect(find.text('HISTORIA ← null'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(2));

      // Y desde el wizard, el back vuelve a la tab (portal, peso base).
      await backAndroid(tester);
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(1));
    },
  );

  testWidgets(
    'M1.3: back desde la tab no-raíz y desde un destino SIEMPRE aterriza '
    'en Inicio; canPop false SOLO en la tab raíz (allí el back cierra)',
    (tester) async {
      // Modelo M5.4: `canPop == false` ya NO es el estado base de «toda
      // tab», solo de la tab RAÍZ (Inicio): las tabs no-raíz quedan
      // SIEMPRE `[Inicio, tab]` (canPop true ⇒ el back de Android aterriza
      // en Inicio, jamás cierra el app) y los destinos apilados encima
      // (`abrirPantallaMovil`) desandan de a uno hasta llegar a Inicio. La
      // condición de cierre emerje del stack — SIN un `if (estoyEnInicio)`.
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // En la tab Inicio (raíz, peso base): el próximo pop es del
      // Navigator raíz — el sistema cerraría el app (M5.4-2). Única tab
      // con canPop false.
      expect(
        tester.element(find.text('PORTAL')).canPop(),
        isFalse,
        reason: 'tab raíz: canPop false ⇒ el back de Android cierra el '
            'app — comportamiento correcto únicamente en Inicio',
      );

      // Tap de una tab NO-raíz por la fachada: [Inicio, wizard] = 2 ⇒
      // canPop TRUE: el back TIENE adónde ir (Inicio), no cierra.
      irATabMovilEn(router, RutaApp.pacienteReservarOrden);
      await tester.pumpAndSettle();
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(2));
      expect(
        tester.element(find.text('RESERVA (wizard)')).canPop(),
        isTrue,
        reason: 'tab no-raíz: SIEMPRE queda [Inicio, tab] ⇒ canPop true — '
            'el «back desde cada tab → Inicio» del M5.4 lo garantiza el '
            'reset+push de la fachada, no un condicional',
      );

      // Back de Android desde la tab no-raíz: aterriza en Inicio. La
      // pila vuelve al peso base — no queda ningún estado fantasma.
      await backAndroid(tester);
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(find.text('RESERVA (wizard)'), findsNothing);
      expect(paginasVisiblesDelShell(router), equals(1));
      expect(
        tester.element(find.text('PORTAL')).canPop(),
        isFalse,
        reason: 'de vuelta en la tab raíz, canPop false otra vez — el '
            'cierre del app emerge del stack, sin programarlo',
      );

      // Abrir un destino consumible con la rama push limpia de la cota:
      // se abre DESDE Inicio (call site real: las tarjetas del portal) —
      // [Inicio, Historia] y canPop true sobre el push.
      abrirPorContexto(tester, 'PORTAL', RutaApp.pacienteHistoriaClinica);
      await tester.pumpAndSettle();
      expect(
        tester.element(find.text('HISTORIA ← null')).canPop(),
        isTrue,
        reason: 'con un destino apilado, canPop true: el back desanda '
            'hacia Inicio (la base SIEMPRE es la tab raíz)',
      );

      // Back (pop de Android) desde el destino: Inicio, peso base.
      await backAndroid(tester);
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(find.text('HISTORIA ← null'), findsNothing);
      expect(paginasVisiblesDelShell(router), equals(1));
    },
  );

  testWidgets(
    'M1.2: el extra llega INTACTO al builder en push, en pushReplacement '
    'y en el apilar',
    (tester) async {
      // El estado entre pantallas (caso M3.2: el mail del «recuperar
      // password»; caso M4.1: los datos de la orden wizard→confirmación)
      // viaja por `extra:` — la fachada lo pasa ASÍ COMO LLEGA en las
      // tres ramas (push / pushReplacement / push de apilar) y el builder
      // lo lee de `state.extra`.
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // Rama push con extra (como el mail del login, M3.2).
      abrirPorContexto(
        tester,
        'PORTAL',
        RutaApp.pacienteHistoriaClinica,
        extra: 'correo@push.demo',
      );
      await tester.pumpAndSettle();
      expect(find.text('HISTORIA ← correo@push.demo'), findsOneWidget);
      expect(
        extrasVistosPorVista,
        contains('HISTORIA ← correo@push.demo'),
        reason: 'el builder recibió el extra intacto en la rama push '
            '(en frames posteriores puede re-armarse y repetir registros: '
            'se aguarda el registro, no la posición)',
      );

      // Segundo abrir SIN apilar, ya en la cota: pushReplacement con OTRO
      // extra (el estado nuevo reemplaza el viejo, intacto también).
      abrirPorContexto(
        tester,
        'HISTORIA ← correo@push.demo',
        RutaApp.pacienteReservaConfirmada,
        extra: 'orden@reemplazo.demo',
      );
      await tester.pumpAndSettle();
      expect(
        find.text('CONFIRMADA ← orden@reemplazo.demo'),
        findsOneWidget,
      );
      expect(
        extrasVistosPorVista,
        contains('CONFIRMADA ← orden@reemplazo.demo'),
        reason: 'el builder recibió el extra intacto en la rama de '
            'reemplazo (pushReplacementNamed, param extra:)',
      );

      // Apilar con extra también lo preserva (wizard→confirmación, M4.1).
      abrirPorContexto(
        tester,
        'CONFIRMADA ← orden@reemplazo.demo',
        RutaApp.pacienteHistoriaClinica,
        extra: 'datos-orden-wizard',
        apilar: true,
      );
      await tester.pumpAndSettle();
      expect(paginasVisiblesDelShell(router), equals(3));
      expect(
        find.text('HISTORIA ← datos-orden-wizard'),
        findsOneWidget,
      );
      expect(
        extrasVistosPorVista,
        contains('HISTORIA ← datos-orden-wizard'),
        reason: 'el builder recibió el extra intacto en la rama apilar',
      );
    },
  );

  testWidgets(
    'M5.3 (aceite): tour Inicio→Reservar→Historia→Reservar — back ×3 cae '
    'en Inicio y el próximo pop cierra el app',
    (tester) async {
      // TEST DE ACEITE del recorrido REAL del cliente (M5.3 del plan): usa
      // EXCLUSIVAMENTE la fachada pública (irATabMovil/irATabMovilEn y
      // abrirPantallaMovil/abrirPantallaMovilEn). Es el «seguro» de la
      // regla ÚNICA del README: «En el cliente móvil, navegación = fachada;
      // resets = goNamed directo». Si un dev futuro cambia una tab a
      // `pushNamed` suelto (la pila crece) o un `abrirPantallaMovil` a
      // `apilar: true` indiscriminado, la pila deja de respetar
      // [nivelMaximoPilaMovil] O el back deja de aterrizar en Inicio —
      // este test ROMPE. No hay segunda defensa.
      //
      // Recorrido con la geometría del harness (3 tabs + destinos
      // consumibles): la tab Inicio es `RutaApp.paciente` (nombre de ruta
      // `paciente`; el plan la llama «pacienteInicio»), Reservar es la tab
      // `RutaApp.pacienteReservarOrden` y los destinos consumibles son
      // `pacienteHistoriaClinica` y `pacienteReservaConfirmada`.
      // Con el modelo M5.4 los tramos de tab no-raíz quedan a profundidad
      // 2 (la pila fija [Inicio, tab]); la lectura intermedia
      // `expectProfundidadEnCota` congela el valor tramo por tramo.
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // Registra el cierre del SISTEMA: cuando el shell ya no tiene nada
      // que popear, `handlePopRoute` devuelve false y delega en
      // `SystemNavigator.pop` (Android cerraría la app). El MethodChannel
      // real no responde en el host de pruebas, así que se mockea solo para
      // observar la delegación sin ensuciar el test.
      final List<MethodCall> cierresDelSistema = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'SystemNavigator.pop') {
            cierresDelSistema.add(call);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      // Peso base (M1.2): la tab Inicio (raíz) mide 1 página visible.
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expectProfundidadEnCota(router, exacta: 1);

      // 1) Inicio → Reservar (tab NO-raíz): la barra inferior usa
      // `irATabMovil` con el modelo M5.4 (reset + apilar): la pila queda
      // FIJA [Inicio, Reservar] = 2 páginas. El URI del provider NO
      // cambia (el goNamed lo dejó en /paciente y el pushNamed no lo
      // actualiza); el destino REAL se lee del currentConfiguration.
      irTabPorContexto(
        marcador: 'PORTAL',
        destino: RutaApp.pacienteReservarOrden,
        tester: tester,
      );
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.pacienteReservarOrden.name);
      expectProfundidadEnCota(router, exacta: 2);

      // 1b) Re-tap de la MISMA tab: no-op estricto — la pila ya es
      // exactamente [Inicio, Reservar]; ni un match nuevo en el árbol
      // (sigue en 3: shell + Inicio + el match imperativo de la tab).
      irTabPorContexto(
        marcador: 'RESERVA (wizard)',
        destino: RutaApp.pacienteReservarOrden,
        tester: tester,
      );
      await tester.pumpAndSettle();
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(matchesDelArbol(router), equals(3));
      expectProfundidadEnCota(router, exacta: 2);

      // 2) Reservar → Historia (destino consumible): va por
      // `abrirPantallaMovil` con la pila YA en la cota ([Inicio, Reservar]
      // = 2) ⇒ REEMPLAZA el tope: [Inicio, Historia], profundidad 2,
      // nunca por encima. El próximo back va directo a Inicio (la tab que
      // estaba debajo fue reemplazada; no quedó pila intermedia).
      abrirPorContexto(tester, 'RESERVA (wizard)', RutaApp.pacienteHistoriaClinica);
      await tester.pumpAndSettle();
      expect(find.text('RESERVA (wizard)'), findsNothing);
      expect(find.text('HISTORIA ← null'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.pacienteHistoriaClinica.name);
      expectProfundidadEnCota(router, exacta: 2);

      // 3) Historia → Reservar (tab): `irATabMovilEn` RE-FABRICA la pila
      // determinista [Inicio, Reservar]: el reset descarta el destino
      // consumible y el push re-apila la tab (si la tab fuera `pushNamed`
      // suelto, acá la profundidad crecería y el test rompería).
      irATabMovilEn(router, RutaApp.pacienteReservarOrden);
      await tester.pumpAndSettle();
      expect(find.text('HISTORIA ← null'), findsNothing);
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.pacienteReservarOrden.name);
      expectProfundidadEnCota(router, exacta: 2);

      // 4) Reservar → Inicio (tab RAÍZ): el `goNamed` (rama del `if` de la
      // fachada) resetea el shell a su peso base — estado donde el back de
      // Android cierra el app (M5.4-2).
      irATabMovilEn(router, RutaApp.paciente);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('PORTAL'), findsOneWidget);
      expectProfundidadEnCota(router, exacta: 1);

      // 5) Inicio → Reservar (destino consumible/wizard): es el call site
      // real de la tarjeta «Reservar orden» del portal. Queda
      // [Inicio, Reservar] = 2 = cota; todavía NO se consumió más.
      abrirPorContexto(tester, 'PORTAL', RutaApp.pacienteReservarOrden);
      await tester.pumpAndSettle();
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.pacienteReservarOrden.name);
      expectProfundidadEnCota(router, exacta: 2);

      // 6) back ×3 desde el último destino: el primer pop desanda el único
      // destino apilado y cae en la tab inicial; los dos siguientes ya no
      // tienen NADA que popear dentro del shell (el sistema cerraría).
      final bool primerBack = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(primerBack, isTrue, reason: 'el pop del destino lo maneja el Navigator del shell');
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.paciente.name);
      expectProfundidadEnCota(router, exacta: 1);
      expect(
        tester.element(find.text('PORTAL')).canPop(),
        isFalse,
        reason: 'en la tab Inicio no hay pila que popear: el próximo pop es '
            'del Navigator raíz (Android cierra el app)',
      );

      final bool segundoBack = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final bool tercerBack = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(segundoBack, isFalse, reason: 'ya no hay nada apilado en el shell');
      expect(tercerBack, isFalse, reason: 'idem: el shell sigue en el peso base');

      // Tras los 3 backs la ruta ACTIVA es la tab inicial y la
      // configuración volvió al peso base: 1 match top-level (el shell),
      // 2 matches de árbol y 1 página visible.
      expect(nombreRutaActiva(router), RutaApp.paciente.name);
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(router.routerDelegate.currentConfiguration.matches.length, equals(1));
      expect(matchesDelArbol(router), equals(2));
      expectProfundidadEnCota(router, exacta: 1);
      expect(tester.element(find.text('PORTAL')).canPop(), isFalse);

      // El PRÓXIMO `handlePopRoute()` NO tiene nada más que popear en el
      // shell: go_router devuelve false y Flutter delega en
      // `SystemNavigator.pop` — el sistema cerraría la app. Es el cierre
      // «gratis» que emerge del stack, sin `if (estoyEnInicio)`.
      final int cierresAntes = cierresDelSistema.length;
      final bool proximoPop = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(proximoPop, isFalse);
      expect(
        cierresDelSistema.length,
        cierresAntes + 1,
        reason: 'sin rutas popeables el pop del sistema se delega a '
            'SystemNavigator.pop (Android cerraría el app)',
      );
      expect(nombreRutaActiva(router), RutaApp.paciente.name);
      expectProfundidadEnCota(router, exacta: 1);
    },
  );

  testWidgets(
    'ETA 2 (plan móvil 10): la tab «Reservas» (pacienteReservas) sigue el '
    'MISMO modelo M5.4 — pila fija [Inicio, Reservas], re-tap no-op y back '
    '→ Inicio; y la ruta del wizard sigue abrible como destino',
    (tester) async {
      // La pestaña nueva reemplaza a «Reservar» en el tab bar (ETA 2):
      // el INVARIANTE de la fachada no cambia. El wizard NO muere: su ruta
      // sigue registrada y los destinos apilados (atajo del portal, FAB de
      // la ETA 3) la abren con abrirPantallaMovil — deep-link testeado al
      // final de este caso.
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // Inicio (peso base) → tab Reservas (no-raíz): reset+push ⇒ pila
      // FIJA [Inicio, Reservas] = 2 páginas; URI del provider en
      // /paciente (matiz go+push), destino real en el delegate.
      irTabPorContexto(
        marcador: 'PORTAL',
        destino: RutaApp.pacienteReservas,
        tester: tester,
      );
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, RutaApp.paciente.path);
      expect(find.text('RESERVAS (listado)'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.pacienteReservas.name);
      expect(paginasVisiblesDelShell(router), equals(2));
      expect(
        tester.element(find.text('RESERVAS (listado)')).canPop(),
        isTrue,
        reason: 'tab no-raíz: back → Inicio, nunca cierra el app',
      );

      // Re-tap de la tab activa: no-op estricto (conserva scroll/VM).
      irTabPorContexto(
        marcador: 'RESERVAS (listado)',
        destino: RutaApp.pacienteReservas,
        tester: tester,
      );
      await tester.pumpAndSettle();
      expect(find.text('RESERVAS (listado)'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(2));
      expect(matchesDelArbol(router), equals(3));

      // El wizard sigue abrible como DESTINO (ya no es tab): desde la
      // pestaña Reservas, abrirPantallaMovil apila (hay lugar en la cota)
      // ⇒ [Inicio, Reservas, Wizard] — la ruta del deep-link vive.
      abrirPorContexto(
        tester,
        'RESERVAS (listado)',
        RutaApp.pacienteReservarOrden,
      );
      await tester.pumpAndSettle();
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.pacienteReservarOrden.name);
      expect(paginasVisiblesDelShell(router), equals(2),
          reason: 'la pestaña ya estaba en la cota: abrir REEMPLAZA el tope');

      // Back desde el wizard: aterriza en Inicio (la pestaña de origen fue
      // reemplazada — geometría congelada del M1.2, invariante intacto).
      await backAndroid(tester);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(find.text('RESERVA (wizard)'), findsNothing);
      expect(paginasVisiblesDelShell(router), equals(1));
      expect(tester.element(find.text('PORTAL')).canPop(), isFalse);
    },
  );

  testWidgets(
    'ETA 3 (plan móvil 10): el FAB de la pestaña Reservas apila el wizard '
    'con apilar:true — pila CONGELADA [Inicio, Reservas, Wizard] y el back '
    'vuelve a la PESTAÑA con su estado (anti pushReplacement, riesgo nº1)',
    (tester) async {
      // Riesgo nº1 del plan (§8.1): desde una tab la pila visible ya es
      // [Inicio, Reservas] = cota 2, así que un `abrirPantallaMovil` SIN
      // apilar haría pushReplacement y MATARÍA la pestaña (el back del
      // wizard iría a Inicio y los filtros/solapa se perderían). El call
      // site real (`seleccionarShellPaciente` de `rutas_roles.dart`) abre
      // el wizard con `apilar: true` — este test congela la geometría que
      // produce, EXACTAMENTE la fachada que usa el FAB.
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // Tab Reservas (modelo M5.4): pila fija [Inicio, Reservas] = 2.
      irTabPorContexto(
        marcador: 'PORTAL',
        destino: RutaApp.pacienteReservas,
        tester: tester,
      );
      await tester.pumpAndSettle();
      expect(find.text('RESERVAS (listado)'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(2));

      // Tap del FAB: la fachada del call site real es
      // `abrirPantallaMovil(context, pacienteReservarOrden, apilar: true)`.
      abrirPorContexto(
        tester,
        'RESERVAS (listado)',
        RutaApp.pacienteReservarOrden,
        apilar: true,
      );
      await tester.pumpAndSettle();

      // GEOMETRÍA CONGELADA: [Inicio, Reservas, Wizard] = 3 páginas
      // visibles (sobre la cota a propósito, como wizard→confirmación) —
      // el push APILA, no reemplaza: la pestaña Reservas sigue VIVA
      // debajo (offstage; con un pushReplacement habría muerto).
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.pacienteReservarOrden.name);
      expect(paginasVisiblesDelShell(router), equals(3));
      expect(matchesDelArbol(router), equals(4));
      expect(
        find.text('RESERVAS (listado)', skipOffstage: false),
        findsOneWidget,
        reason: 'la pestaña Reservas SOBREVIVE debajo del wizard apilado '
            '(es la que conserva el estado de filtros/solapa)',
      );

      // Back desde el wizard: vuelve a la PESTAÑA (no a Inicio) — la
      // pestaña se destapa CON SU ESTADO (misma instancia de página
      // preservada por el Navigator del shell).
      await backAndroid(tester);
      expect(find.text('RESERVAS (listado)'), findsOneWidget);
      expect(find.text('RESERVA (wizard)'), findsNothing);
      expect(nombreRutaActiva(router), RutaApp.pacienteReservas.name);
      expect(paginasVisiblesDelShell(router), equals(2));

      // Y el recorrido de la fachada sigue intacto: un back más aterriza
      // en Inicio (peso base).
      await backAndroid(tester);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(nombreRutaActiva(router), RutaApp.paciente.name);
      expect(paginasVisiblesDelShell(router), equals(1));
      expect(tester.element(find.text('PORTAL')).canPop(), isFalse);
    },
  );

  testWidgets(
    'ETA 4 (plan móvil 10): el reset «Nueva Reserva» de la confirmación '
    '(goNamed(paciente) + pushNamed(wizard)) deja la pila [Inicio, Wizard] '
    'fresca y normalizada — el back vuelve a Inicio, jamás cierra el app',
    (tester) async {
      // La confirmación YA NO puede resetear con `goNamed(wizard)` a
      // secas: desde la ETA 2 el wizard no es pestaña y ese reset dejaría
      // la pila `[Wizard]` SIN Inicio ⇒ el back de Android cerraría el
      // app. La vista (F9) reproduce el patrón «reset + apilar» de la
      // fachada (la MISMA secuencia de dos llamadas de `irATabMovilEn`):
      // este test congela la geometría que produce, partiendo del peor
      // caso real — la confirmación apilada a profundidad 4
      // ([Inicio, Reservas, Wizard, Conf], FAB → wizard → confirmación).
      final router = routerPrueba();
      addTearDown(router.dispose);
      await bombearApp(tester, router);

      // Arriba de la pila del caso real: tab Reservas (2) → FAB apila
      // wizard (3) → wizard apila confirmación (4).
      irTabPorContexto(
        marcador: 'PORTAL',
        destino: RutaApp.pacienteReservas,
        tester: tester,
      );
      await tester.pumpAndSettle();
      abrirPorContexto(
        tester,
        'RESERVAS (listado)',
        RutaApp.pacienteReservarOrden,
        apilar: true,
      );
      await tester.pumpAndSettle();
      abrirPorContexto(
        tester,
        'RESERVA (wizard)',
        RutaApp.pacienteReservaConfirmada,
        apilar: true,
      );
      await tester.pumpAndSettle();
      expect(find.text('CONFIRMADA ← null'), findsOneWidget);
      expect(paginasVisiblesDelShell(router), equals(4));

      // El reset EXACTO que ejecuta el botón «Nueva Reserva» de
      // `confirmacion_reserva_movil_view.dart` (dos llamadas secuenciales,
      // como la fachada: no hay helper aparte).
      router.goNamed(RutaApp.paciente.name);
      router.pushNamed(RutaApp.pacienteReservarOrden.name);
      await tester.pumpAndSettle();

      // GEOMETRÍA congelada: [Inicio, Wizard] = 2 páginas visibles — el
      // reset descarta la pestaña y la confirmación (ningún huérfano) y
      // el wizard arranca FRESCO sobre una base Inicio sólida.
      expect(find.text('RESERVA (wizard)'), findsOneWidget);
      expect(find.text('CONFIRMADA ← null'), findsNothing);
      expect(find.text('RESERVAS (listado)'), findsNothing);
      expect(nombreRutaActiva(router), RutaApp.pacienteReservarOrden.name);
      expect(paginasVisiblesDelShell(router), equals(2));
      expect(matchesDelArbol(router), equals(3));
      expect(router.routeInformationProvider.value.uri.path,
          RutaApp.paciente.path,
          reason: 'el goNamed del reset fija el URI en /paciente y el '
              'pushNamed no lo actualiza (matiz go+push de la fachada)');
      expect(
        find.text('PORTAL', skipOffstage: false),
        findsOneWidget,
        reason: 'la base Inicio del reset quedó VIVA debajo del wizard '
            '(el back tiene adónde ir)',
      );
      expect(
        tester.element(find.text('RESERVA (wizard)')).canPop(),
        isTrue,
        reason: 'pila [Inicio, Wizard]: el back desanda a Inicio, NO '
            'cierra el app',
      );

      // Back desde el wizard fresco: aterriza en Inicio (peso base) —
      // nunca un cierre del app por la pila huérfana que evitó el reset.
      await backAndroid(tester);
      expect(find.text('PORTAL'), findsOneWidget);
      expect(find.text('RESERVA (wizard)'), findsNothing);
      expect(nombreRutaActiva(router), RutaApp.paciente.name);
      expect(paginasVisiblesDelShell(router), equals(1));
      expect(tester.element(find.text('PORTAL')).canPop(), isFalse);
    },
  );
}
