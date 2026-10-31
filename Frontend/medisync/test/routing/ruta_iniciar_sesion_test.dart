import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/compartidas/iniciar_sesion/iniciar_sesion_view.dart';

void main() {
  group('RutaApp.iniciarSesion (§7.2)', () {
    test('path y name del enum', () {
      expect(RutaApp.iniciarSesion.path, '/iniciar-sesion');
      expect(RutaApp.iniciarSesion.name, 'iniciarSesion');
    });
  });

  group('Router · ruta /iniciar-sesion', () {
    testWidgets('`crearAppRouter(sesion: …)` registra la ruta: goNamed navega al path',
        (tester) async {
      final sesion = SesionActual();
      addTearDown(sesion.dispose);
      final router =
          crearAppRouter(ubicacionInicial: RutaApp.inicio.path, sesion: sesion);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      // Navega al NAME de la ruta (como harán el navbar y los redirects).
      router.goNamed(RutaApp.iniciarSesion.name);
      await tester.pumpAndSettle();

      expect(find.byType(IniciarSesionView), findsOneWidget);
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.iniciarSesion.path,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('URL directa a la ruta, con la sesión del app (§7.5)', (tester) async {
      final sesion = SesionActual();
      addTearDown(sesion.dispose);
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.iniciarSesion.path,
        sesion: sesion,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.byType(IniciarSesionView), findsOneWidget);
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.iniciarSesion.path,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin `sesion` (default null) la ruta sigue construyendo la vista '
        '(retrocompatibilidad §7.3)', (tester) async {
      final router = crearAppRouter(
        ubicacionInicial: RutaApp.iniciarSesion.path,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.byType(IniciarSesionView), findsOneWidget);
      expect(find.text('Bienvenido'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        RutaApp.iniciarSesion.path,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
