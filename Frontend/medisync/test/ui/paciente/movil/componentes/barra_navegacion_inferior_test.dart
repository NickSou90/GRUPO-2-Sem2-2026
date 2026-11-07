import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/componentes/barra_navegacion_inferior.dart';

const _destinos = [
  DestinoTabMovil(
    etiqueta: 'Inicio',
    icono: Icons.home,
    ruta: RutaApp.paciente,
  ),
  DestinoTabMovil(
    etiqueta: 'Reservar',
    icono: Icons.edit_calendar,
    ruta: RutaApp.pacienteReservarOrden,
  ),
  DestinoTabMovil(
    etiqueta: 'Historia',
    icono: Icons.assignment,
    ruta: RutaApp.pacienteHistoriaClinica,
  ),
];

void main() {
  testWidgets('BarraNavegacionInferior marca la pestaña activa', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          bottomNavigationBar: BarraNavegacionInferior(
            destinos: _destinos,
            destinoActual: RutaApp.pacienteReservarOrden,
            // Sin callback: en este test no se navega.
            onSeleccionar: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Reservar'), findsOneWidget);
    expect(find.text('Historia'), findsOneWidget);
    expect(find.byIcon(Icons.edit_calendar), findsOneWidget);

    final estiloActivar = tester.widget<Text>(find.text('Reservar')).style!;
    expect(estiloActivar.color, AppTheme.primario);
    expect(estiloActivar.fontWeight, FontWeight.w700);

    final estiloInactivar = tester.widget<Text>(find.text('Inicio')).style!;
    expect(estiloInactivar.color, AppTheme.textoSecundario);
    expect(estiloInactivar.fontWeight, FontWeight.w500);
    expect(tester.takeException(), isNull);
  });

  testWidgets('BarraNavegacionInferior avisa la pestaña tocada', (
    tester,
  ) async {
    final tocadas = <RutaApp>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          bottomNavigationBar: BarraNavegacionInferior(
            destinos: _destinos,
            destinoActual: RutaApp.paciente,
            onSeleccionar: (ruta) => tocadas.add(ruta),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Historia'));
    await tester.pump();
    expect(tocadas, [RutaApp.pacienteHistoriaClinica]);

    // La barra respeta su altura de 64px (SafeArea inferior incluida):
    // la comparación es EXACTA (±1px del borde) — una barra que se estire a
    // toda la pantalla en el slot del Scaffold debe fallar acá.
    final barra = tester.getSize(find.byType(BarraNavegacionInferior));
    expect(barra.height, closeTo(AppTheme.altoTabBar, 1.0));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'La barra NO tapa el body en el slot del Scaffold (bug del merge 2026-11-01)',
    (tester) async {
      // Reproducción del bug del merge (regresión F2): como hijo DIRECTO del
      // slot bottomNavigationBar, la Row con Expanded se medía sin tope
      // vertical y las pestañas se estiraban a TODA la ventana (430×950):
      // el body quedaba con altura 0, el contenido no se veía y los taps
      // los absorbía la barra trasparente. La barra DEBE medir ~64px y
      // quedar pegada abajo, con las pestañas de 64px de alto.
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: const Text('cuerpo del portal'),
            bottomNavigationBar: BarraNavegacionInferior(
              destinos: _destinos,
              destinoActual: RutaApp.paciente,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Barra pegada abajo con su alto de diseño (±1px del borde decorativo).
      final barra = tester.getRect(find.byType(BarraNavegacionInferior));
      expect(barra.bottom, 950.0);
      expect(barra.height, closeTo(AppTheme.altoTabBar, 1.0));

      // Cada pestaña mide su alto de diseño (no toda la ventana).
      final pestana = tester.getRect(find.widgetWithText(InkWell, 'Reservar'));
      expect(pestana.height, closeTo(AppTheme.altoTabBar, 1.0));
      expect(pestana.bottom, 950.0);

      // El body sigue con su espacio: el texto queda por encima de la barra.
      final cuerpo = tester.getRect(find.text('cuerpo del portal'));
      expect(cuerpo.bottom, lessThanOrEqualTo(barra.top));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('BarraNavegacionInferior navega con goNamed al tocar', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: RutaApp.paciente.path,
      routes: [
        GoRoute(
          path: RutaApp.paciente.path,
          name: RutaApp.paciente.name,
          builder: (context, state) => Scaffold(
            bottomNavigationBar: BarraNavegacionInferior(
              destinos: _destinos,
              destinoActual: RutaApp.paciente,
            ),
          ),
        ),
        GoRoute(
          path: RutaApp.pacienteHistoriaClinica.path,
          name: RutaApp.pacienteHistoriaClinica.name,
          builder: (context, state) => const Scaffold(body: Text('Historial')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.claro, routerConfig: router),
    );
    await tester.pumpAndSettle();

    // Sin callback: el comportamiento por defecto navega con context.goNamed.
    await tester.tap(find.text('Historia'));
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.pacienteHistoriaClinica.path,
    );
    expect(tester.takeException(), isNull);
  });
}
