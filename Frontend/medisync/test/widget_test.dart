import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisync/app.dart';
import 'package:medisync/routing/ruta_app.dart';

void main() {
  Future<void> pulsar(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('La agenda inicia sin pacientes ni reservas de demostración', (
    tester,
  ) async {
    await tester.pumpWidget(const MediSyncApp());
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .goNamed(RutaApp.medico.name);
    await tester.pumpAndSettle();
    await pulsar(tester, find.byKey(const ValueKey('acceso-medico-turnos')));

    expect(find.text('Días con turnos'), findsOneWidget);
    expect(find.text('Turnos asignados'), findsNothing);
    expect(find.textContaining('Agenda de demostración'), findsNothing);
    expect(find.byType(ListTile), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Inicio se adapta a un ancho de $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MediSyncApp());
      await tester.pumpAndSettle();

      expect(find.text('Novedades'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
