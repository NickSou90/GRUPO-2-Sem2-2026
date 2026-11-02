import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/routing/ruta_app.dart';

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('El arranque móvil (default) abre el login en $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Default (sin ubicación explícita): MÓVIL (plan Móvil 1, M3) arranca
      // en el login móvil `/iniciar-sesion`.
      await tester.pumpWidget(const MediSyncApp());
      await tester.pumpAndSettle();

      expect(find.text('Bienvenido'), findsOneWidget);
      expect(
        find.text('Ingresa tus datos para iniciar sesión'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('En $ancho con ubicación explícita `/` el portal público sigue '
        'intacto', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // La web (y el flujo explícito) arranca en el portal público y abre el
      // login como pop-up de esa landing (upstream CU 1.1 M3, sin cambios).
      // NOTE: testWidgets propio para que el State de MediSyncApp no se
      // REUSE del test anterior (pumpWidget actualiza el mismo Type sin
      // remontar; el router integrado recrearía el default anterior).
      await tester.pumpWidget(
        MediSyncApp(ubicacionInicial: RutaApp.inicio.path),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No hay novedades institucionales disponibles.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
