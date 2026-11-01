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

    // La barra respeta su altura de 64px (SafeArea inferior incluida).
    final barra = tester.getSize(find.byType(BarraNavegacionInferior));
    expect(barra.height, greaterThanOrEqualTo(AppTheme.altoTabBar));
    expect(tester.takeException(), isNull);
  });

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
