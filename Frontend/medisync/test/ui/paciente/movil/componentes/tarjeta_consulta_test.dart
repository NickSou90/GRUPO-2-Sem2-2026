import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/componentes/tarjeta_consulta.dart';

void main() {
  // Viernes 06/11/2026 10:30 h (el seed del mockup: viernes, 10:30).
  final fecha = DateTime(2026, 11, 6, 10, 30);

  testWidgets(
    'TarjetaConsulta muestra tile de fecha, insignia, especialidad y lugar',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: TarjetaConsulta(
              fecha: fecha,
              especialidad: 'Cardiología',
              lugar: 'Consultorio 3 · Orden MS-74921 · Número 7',
            ),
          ),
        ),
      );

      // Tile de fecha: mes abreviado ES en mayúsculas + día numérico.
      expect(find.text('NOV'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      // Insignia verde del estado (uppercase).
      expect(find.text('CONSULTA AGENDADA'), findsOneWidget);
      // Especialidad y fecha formateada larga con hora.
      expect(find.text('Cardiología'), findsOneWidget);
      expect(find.text('viernes 6 de noviembre, 10:30 h'), findsOneWidget);
      // Línea de lugar con pin.
      expect(find.byIcon(Icons.place), findsOneWidget);
      expect(
        find.text('Consultorio 3 · Orden MS-74921 · Número 7'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('TarjetaConsulta sin overflow en 320px con textos largos', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: TarjetaConsulta(
            fecha: fecha,
            especialidad: 'Dermatología clínica y quirúrgica',
            lugar: 'Consultorio 12 · Orden MS-9999999999 · Número 999 · Piso 3',
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('formatearFechaLarga produce el formato corto del mockup', () {
    expect(
      TarjetaConsulta.formatearFechaLarga(DateTime(2027, 1, 2, 9, 5)),
      'sábado 2 de enero, 09:05 h',
    );
    expect(
      TarjetaConsulta.formatearFechaLarga(DateTime(2026, 12, 31, 23, 59)),
      'jueves 31 de diciembre, 23:59 h',
    );
  });

  testWidgets('La insignia usa el token exito (verde)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: TarjetaConsulta(
            fecha: fecha,
            especialidad: 'Odontología',
            lugar: 'Consultorio 1',
          ),
        ),
      ),
    );
    final insignia = tester.widget<Text>(find.text('CONSULTA AGENDADA'));
    expect(insignia.style!.color, AppTheme.exito);
    expect(tester.takeException(), isNull);
  });
}
