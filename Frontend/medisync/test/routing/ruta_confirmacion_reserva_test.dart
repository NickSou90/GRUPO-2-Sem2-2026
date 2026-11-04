// Test de routing de la confirmación de reserva (CU 2.2 fase visual) —
// plan §10 M4: la ruta resuelve con el shell del paciente (navbar presente,
// marcando «Reservar orden» vía el `orElse` del shell) y la apertura sin
// datos muestra el aviso sin crash.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/routing/app_router.dart';
import 'package:medisync/routing/ruta_app.dart';
import 'package:medisync/ui/paciente/componentes/navbar_paciente.dart';

void main() {
  testWidgets('Acceso directo por URL a la confirmación (sin datos)', (
    tester,
  ) async {
    final router = crearAppRouter(
      ubicacionInicial: RutaApp.pacienteReservaConfirmada.path,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    // El shell del paciente apila el navbar sobre el ticket/aviso.
    expect(find.byType(NavbarPaciente), findsOneWidget);
    expect(
      find.text('No hay datos de la reserva para mostrar.'),
      findsOneWidget,
    );
    expect(router.routeInformationProvider.value.uri.path,
        '/paciente/reserva-confirmada');
    expect(tester.takeException(), isNull);
  });
}
