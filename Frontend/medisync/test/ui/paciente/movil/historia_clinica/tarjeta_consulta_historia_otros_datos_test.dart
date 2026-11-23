import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/componentes/tarjeta_consulta_historia.dart';

ConsultaClinica _consulta({String? otrosDatos}) => ConsultaClinica(
  id: '5',
  pacienteId: '',
  medico: 'Luis Gómez',
  especialidad: 'Cardiología',
  fecha: DateTime(2026, 11, 2),
  diagnostico: 'Hipertensión',
  otrosDatos: otrosDatos,
  traeHora: false,
);

Future<void> _montarYDesplegar(
  WidgetTester tester,
  ConsultaClinica consulta,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.claro,
      home: Scaffold(
        body: SingleChildScrollView(
          child: TarjetaConsultaHistoria(consulta: consulta),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Ver detalles'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('La historia del paciente muestra las observaciones opcionales', (
    tester,
  ) async {
    await _montarYDesplegar(
      tester,
      _consulta(otrosDatos: 'Trae estudios previos'),
    );

    expect(find.text('OTROS DATOS U OBSERVACIONES'), findsOneWidget);
    expect(find.text('Trae estudios previos'), findsOneWidget);
  });

  testWidgets('Sin observaciones no aparece el ítem', (tester) async {
    await _montarYDesplegar(tester, _consulta());

    expect(find.text('Hipertensión'), findsOneWidget);
    expect(find.text('OTROS DATOS U OBSERVACIONES'), findsNothing);
  });
}
