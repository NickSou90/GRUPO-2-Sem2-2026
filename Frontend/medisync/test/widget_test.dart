import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/routing/ruta_app.dart';

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Inicio público se adapta a un ancho de $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Default (sin ubicación explícita): web y móvil arrancan en el portal
      // público mientras el Plan Móvil 1 (M3) no cree la vista de login
      // móvil; la web abre el login como pop-up de esa misma landing.
      await tester.pumpWidget(const MediSyncApp());
      await tester.pumpAndSettle();

      expect(
        find.text('No hay novedades institucionales disponibles.'),
        findsOneWidget,
      );

      // También con ubicación explícita (patrón de los tests web).
      final routerApp = MediSyncApp(ubicacionInicial: RutaApp.inicio.path);
      await tester.pumpWidget(routerApp);
      await tester.pumpAndSettle();
      expect(
        find.text('No hay novedades institucionales disponibles.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
