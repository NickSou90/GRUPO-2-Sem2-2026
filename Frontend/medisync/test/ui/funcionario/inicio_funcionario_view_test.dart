import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';

void main() {
  testWidgets('el inicio presenta los módulos y abre habilitar turno', (
    tester,
  ) async {
    final router = crearAppRouter(ubicacionInicial: RutaApp.funcionario.path);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    for (final modulo in [
      'Alta de turno',
      'Suspender turno',
      'Habilitar turno',
      'Turnos por consultorio',
      'Emitir orden',
      'Novedades',
    ]) {
      expect(find.text(modulo), findsOneWidget);
    }

    await tester.ensureVisible(find.text('Habilitar turno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Habilitar turno'));
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      RutaApp.funcionarioHabilitarTurno.path,
    );
    expect(find.text('Habilitar turno'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
