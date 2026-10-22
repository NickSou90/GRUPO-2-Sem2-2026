import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/app.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/administrador/componentes_admin/navbar_admin.dart';
import 'package:medisync/ui/funcionario/componentes/navbar_funcionario.dart';
import 'package:medisync/ui/medico/componentes/navbar_medico.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';

const _destinos = [
  (
    boton: 'Paciente',
    titulo: 'Inicio de paciente',
    ruta: RutaApp.paciente,
    barra: NavbarPaciente,
  ),
  (
    boton: 'Médico',
    titulo: 'Inicio de médico',
    ruta: RutaApp.medico,
    barra: NavbarMedico,
  ),
  (
    boton: 'Funcionario',
    titulo: 'Inicio de funcionario',
    ruta: RutaApp.funcionario,
    barra: NavbarFuncionario,
  ),
  (
    boton: 'Administrador',
    titulo: 'Inicio de administrador',
    ruta: RutaApp.administrador,
    barra: NavbarAdmin,
  ),
];

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Los cuatro accesos navegan y vuelven en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MediSyncApp());
      await tester.pumpAndSettle();

      for (final destino in _destinos) {
        final boton = find.widgetWithText(OutlinedButton, destino.boton);
        await tester.ensureVisible(boton);
        await tester.tap(boton);
        await tester.pumpAndSettle();
        expect(find.text(destino.titulo), findsOneWidget);
        expect(find.byType(destino.barra), findsOneWidget);
        final router = GoRouter.of(tester.element(find.text(destino.titulo)));
        expect(
          router.routeInformationProvider.value.uri.path,
          destino.ruta.path,
        );

        await tester.tap(
          destino.ruta == RutaApp.administrador
              ? find.byTooltip('Cerrar sesión')
              : find.byTooltip('Volver al inicio público'),
        );
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/');
        expect(find.text('Acceso temporal por rol'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final destino in _destinos) {
    testWidgets('Acceso directo por URL a ${destino.ruta.path}', (
      tester,
    ) async {
      final router = crearAppRouter(ubicacionInicial: destino.ruta.path);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text(destino.titulo), findsOneWidget);
      expect(find.byType(destino.barra), findsOneWidget);

      // Simula una actualización de URL enviada por el navegador.
      await router.routeInformationProvider.didPushRouteInformation(
        RouteInformation(uri: Uri.parse('/')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Acceso temporal por rol'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Una URL desconocida permite volver al inicio', (tester) async {
    final router = crearAppRouter(ubicacionInicial: '/no-existe');
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Página no encontrada'), findsOneWidget);
    await tester.tap(find.text('Volver al inicio público'));
    await tester.pumpAndSettle();
    expect(find.text('Acceso temporal por rol'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/');
    expect(tester.takeException(), isNull);
  });
}
