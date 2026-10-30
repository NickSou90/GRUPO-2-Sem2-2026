import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/app.dart';
import 'package:medisync/ui/medico/otorgar_pase/otorgar_pase_view.dart';
import 'package:medisync/ui/medico/registrar_consulta_medica/registrar_consulta_medica_view.dart';

void main() {
  Future<void> pulsar(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  for (final demo in [true, false]) {
    testWidgets('La agenda demo se puede activar y desactivar: $demo', (
      tester,
    ) async {
      await tester.pumpWidget(MediSyncApp(usarAgendaDemo: demo));
      await tester.pumpAndSettle();
      await pulsar(tester, find.widgetWithText(OutlinedButton, 'Médico'));
      await pulsar(tester, find.text('Ir a Mis turnos'));

      if (!demo) {
        expect(
          find.text('No tenés turnos habilitados para esta semana.'),
          findsOneWidget,
        );
        expect(find.textContaining('Agenda de demostración'), findsNothing);
        return;
      }

      expect(find.textContaining('Agenda de demostración'), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(3));
      await pulsar(tester, find.textContaining('Lunes'));
      expect(find.text('Paciente Demo 01'), findsOneWidget);
      expect(find.text('Paciente Demo 04'), findsOneWidget);
      expect(find.text('Paciente Demo 05'), findsOneWidget);
      expect(find.text('6 consultas para este día'), findsOneWidget);
      await pulsar(tester, find.text('Paciente Demo 01'));
      expect(find.byType(RegistrarConsultaMedicaView), findsOneWidget);

      for (var i = 0; i < 4; i++) {
        final campo = find.byType(TextFormField).at(i);
        await tester.ensureVisible(campo);
        await tester.enterText(campo, 'Dato de demostración $i');
      }
      await pulsar(tester, find.text('Confirmar datos de consulta'));
      await pulsar(tester, find.widgetWithText(OutlinedButton, 'Otorgar pase'));
      expect(find.byType(OtorgarPaseView), findsOneWidget);
      expect(find.text('Paciente Demo 01'), findsOneWidget);
      await pulsar(tester, find.text('Cardiología'));
      await pulsar(tester, find.text('Derivación a otra especialidad'));
      await pulsar(tester, find.widgetWithText(FilledButton, 'Otorgar pase'));
      expect(find.text('Pase preparado para esta consulta.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final ancho in [320.0, 1280.0]) {
    testWidgets('Inicio se adapta a un ancho de $ancho', (tester) async {
      await tester.binding.setSurfaceSize(Size(ancho, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MediSyncApp());

      expect(find.text('Acceso temporal por rol'), findsOneWidget);
      expect(
        find.text('No hay novedades institucionales disponibles.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
