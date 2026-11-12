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
  // Plan móvil 10 (ETA 2): la 2ª pestaña es «Reservas» (el listado), no
  // «Reservar» (el wizard quedó como pantalla apilada).
  DestinoTabMovil(
    etiqueta: 'Reservas',
    icono: Icons.calendar_month,
    ruta: RutaApp.pacienteReservas,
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
            destinoActual: RutaApp.pacienteReservas,
            // Sin callback: en este test no se navega.
            onSeleccionar: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Reservas'), findsOneWidget);
    expect(find.text('Historia'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month), findsOneWidget);

    final estiloActivar = tester.widget<Text>(find.text('Reservas')).style!;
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
      final pestana = tester.getRect(find.widgetWithText(InkWell, 'Reservas'));
      expect(pestana.height, closeTo(AppTheme.altoTabBar, 1.0));
      expect(pestana.bottom, 950.0);

      // El body sigue con su espacio: el texto queda por encima de la barra.
      final cuerpo = tester.getRect(find.text('cuerpo del portal'));
      expect(cuerpo.bottom, lessThanOrEqualTo(barra.top));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('BarraNavegacionInferior navega al tocar (fachada irATabMovil)', (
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

    // Sin callback: el comportamiento por defecto navega con la FACHADA
    // irATabMovil (M2.1 del plan «botón atrás», modelo M5.4). La tab
    // 'Historia' NO es la raíz (`RutaApp.paciente`), así que la fachada
    // navega con la secuencia «reset + apilar»: `goNamed(paciente)`
    // seguida de `pushNamed(pacienteHistoriaClinica)`.
    //
    // MATIZ go+push (documentado en la fachada): el `goNamed` deja el URI
    // del provider en `/paciente` y el `pushNamed` NO lo actualiza ⇒ el
    // URI SIEMPRE refleja Inicio tras un tap de tab no-raíz. La lectura
    // CORRECTA del destino real es el `currentConfiguration` (la ruta del
    // ÚLTIMO match, que también marca el push imperativo). Aserción
    // ESTRICTA: destino final = último match.
    await tester.tap(find.text('Historia'));
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.paciente.path,
      reason: 'matiz go+push: tras un tap de tab no-raíz el URI del '
          'provider siempre refleja Inicio (el URI no es observable en '
          'móviles); el destino real se lee del currentConfiguration',
    );
    expect(
      router.routerDelegate.currentConfiguration.last.route.name,
      RutaApp.pacienteHistoriaClinica.name,
      reason: 'aserción estricta del destino final: la ruta del último '
          'match es la de la pestaña tocada',
    );
    expect(tester.takeException(), isNull);
  });
}
