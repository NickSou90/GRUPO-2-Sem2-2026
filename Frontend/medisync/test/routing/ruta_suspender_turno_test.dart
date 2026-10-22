// Tests de routing del CU 4.2 «Suspender turno»: la ruta
// `/funcionario/suspender-turno` responde (patrón de `app_router_test.dart`,
// con `crearAppRouter` + `ubicacionInicial`), el navbar del inicio de
// funcionario navega a ella y su opción queda marcada activa (patrón de
// `navbars_test.dart`: el `Semantics` de la opción marcada queda `selected`).
//
// El `GoRoute` del router construye `const SuspenderTurnoView()` → usa el
// `TurnoRepoMock` por defecto, que es DETERMINISTA para el listado (siembra
// siempre los mismos 8 turnos; las fechas internas de las reservas solo
// alimentan la RN-11 del preview y no afectan al smoke de la ruta). Para el
// smoke del navbar tampoco hace falta un repo fake: se documenta acá la
// decisión.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/app.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/ui/funcionario/suspender_turno/suspender_turno_view.dart';

/// El H1 «Suspender turno»: su texto se repite en los botones de las tarjetas
/// `HABILITADO` (sin estilo propio) y en la opción homónima del navbar del
/// shell (con `AppTheme.textoNavegacion`), así que el finder se acota a la
/// vista: en su interior el H1 es el único `Text` estilizado (`headlineLarge`).
final tituloH1 = find.descendant(
  of: find.byType(SuspenderTurnoView),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is Text &&
        widget.data == 'Suspender turno' &&
        widget.style != null,
  ),
);

void main() {
  testWidgets('la ruta /funcionario/suspender-turno responde con la pantalla', (
    tester,
  ) async {
    final router = crearAppRouter(
      ubicacionInicial: RutaApp.funcionarioSuspenderTurno.path,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    // la pantalla monta: encabezado e H1 propios del CU + el contador del
    // listado del mock (determinista: siempre 8 turnos)
    expect(find.text('Funcionario · Atención semanal'), findsOneWidget);
    expect(tituloH1, findsOneWidget);
    expect(find.text('8 turno(s) de atención'), findsOneWidget);
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.funcionarioSuspenderTurno.path,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('el navbar del inicio de funcionario navega a la ruta del CU', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MediSyncApp());
    await tester.pumpAndSettle();

    // acceso temporal público → inicio de funcionario (patrón de
    // app_router_test: botón «Funcionario» del bloque de accesos)
    await tester.ensureVisible(
      find.widgetWithText(OutlinedButton, 'Funcionario'),
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Funcionario'));
    await tester.pumpAndSettle();
    expect(find.text('Inicio de funcionario'), findsOneWidget);

    // la opción «Suspender turno» del navbar (ahora conectada) navega
    await tester.tap(
      find.descendant(
        of: find.byType(NavbarFuncionario),
        matching: find.text('Suspender turno'),
      ),
    );
    await tester.pumpAndSettle();

    // aterrizó en la pantalla del CU 4.2 y la URL del router cambió
    expect(find.text('8 turno(s) de atención'), findsOneWidget);
    final router = GoRouter.of(tester.element(find.text('Turnos de atención')));
    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.funcionarioSuspenderTurno.path,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('la opción «Suspender turno» queda marcada activa en el navbar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // Harness de las pantallas del rol del proyecto: `Scaffold` con el
    // `NavbarFuncionario` de la sección actual en `appBar` (la vista del CU
    // 4.2 no define `appBar` propio; el mock por defecto es determinista
    // para el listado, así que el smoke no necesita un repo fake).
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          appBar: NavbarFuncionario(
            seccionActual: SeccionFuncionario.suspenderTurno,
            onSeleccionar: (seccion) {},
          ),
          body: const SuspenderTurnoView(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // patrón de navbars_test: el `Semantics` de la opción marcada queda
    // `selected` (la opción activa es `seccionActual`, no navega sola)
    final opcion = find.descendant(
      of: find.byType(NavbarFuncionario),
      matching: find.text('Suspender turno'),
    );
    final seleccionada = tester.widget<Semantics>(
      find.ancestor(of: opcion, matching: find.byType(Semantics)).first,
    );
    expect(seleccionada.properties.selected, isTrue);
    final inicio = tester.widget<Semantics>(
      find
          .ancestor(
            of: find.descendant(
              of: find.byType(NavbarFuncionario),
              matching: find.text('Inicio'),
            ),
            matching: find.byType(Semantics),
          )
          .first,
    );
    expect(inicio.properties.selected, isFalse);
    expect(tester.takeException(), isNull);
  });
}
