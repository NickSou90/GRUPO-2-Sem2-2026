// Test de la confirmación de reserva SIN datos (CU 2.2 fase visual) —
// plan §10 M4: la pestaña muestra el aviso sin crash.
//
// M1.1/M1.4 (plan Móvil 4): la vista de la WEB `ConfirmacionReservaView`
// solo es alcanzable por la rama web del shell, y `esClienteMovil` es una
// const TRUE en el host de pruebas (como documenta
// `rutas_paciente_movil_test`). Acá se monta la vista SIN datos en un
// `MaterialApp` mínimo; el deep-link de la ruta completa por el lado móvil
// lo cubre `ruta_reserva_confirmada_test`.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/confirmacion_reserva/confirmacion_reserva_view.dart';

void main() {
  testWidgets('Acceso directo sin datos: aviso visible sin crash', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: const Scaffold(
          body: ConfirmacionReservaView(datos: null),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No hay datos de la reserva para mostrar.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
