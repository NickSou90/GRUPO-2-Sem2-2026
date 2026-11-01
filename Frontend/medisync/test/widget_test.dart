import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/routing/ruta_app.dart';

void main() {
  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Móvil: la app abre en el inicio de sesión a $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Sin ubicación explícita, el default móvil es /iniciar-sesion
      // (en el host de pruebas esClienteMovil es true).
      await tester.pumpWidget(const MediSyncApp());
      await tester.pumpAndSettle();

      expect(find.text('Bienvenido'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Web: inicio público se adapta a un ancho de $ancho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // El portal público sigue alcanzable en web; los flujos web
      // arrancan de él (probar con ubicación explícita).
      await tester.pumpWidget(
        MediSyncApp(ubicacionInicial: RutaApp.inicio.path),
      );

      expect(
        find.text('No hay novedades institucionales disponibles.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
