import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/consulta_clinica.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/movil/historia_clinica/componentes/tarjeta_consulta_historia.dart';

ConsultaClinica consultaLlena() => ConsultaClinica(
  id: 'cons-01',
  pacienteId: 'pac-01',
  medico: 'Dr. Orlando Fernández',
  especialidad: 'Terapia',
  fecha: DateTime(2026, 10, 29, 10, 30),
  motivo: 'Consulta de seguimiento de bienestar general.',
  diagnostico: 'Evolución favorable.',
  tratamiento: 'Continuar con pautas de higiene de sueño.',
  instrucciones: 'Mantener registro diario. Proximo control en 30 días.',
);

ConsultaClinica consultaParcial() => ConsultaClinica(
  id: 'cons-02',
  pacienteId: 'pac-01',
  medico: 'Dra. Laura Méndez',
  especialidad: 'Oftalmología',
  fecha: DateTime(2026, 10, 20, 9, 0),
  motivo: 'Control de visión.',
  diagnostico: 'Fatiga visual digital.',
);

void main() {
  Widget tarjeteDe(ConsultaClinica consulta) => MaterialApp(
    theme: AppTheme.claro,
    home: Scaffold(
      body: SingleChildScrollView(child: TarjetaConsultaHistoria(consulta: consulta)),
    ),
  );

  testWidgets('La tarjeta muestra ícono, badge "Realizada", fecha y médico',
      (tester) async {
    await tester.pumpWidget(tarjeteDe(consultaLlena()));

    expect(find.text('Terapia'), findsOneWidget);
    expect(find.text('Realizada'), findsOneWidget);
    expect(find.text('Fecha y Hora'), findsOneWidget);
    expect(
      find.text('jueves 29 de octubre, 10:30 h'),
      findsOneWidget,
    );
    expect(find.text('Médico'), findsOneWidget);
    expect(find.text('Dr. Orlando Fernández'), findsOneWidget);
    // El colapsable está presente (tiene los 4 campos).
    expect(find.text('Ver detalles clínicos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sin campos clínicos no hay colapsable con errores', (tester) async {
    await tester.pumpWidget(
      tarjeteDe(
        ConsultaClinica(
          id: 'cons-x',
          pacienteId: 'pac-01',
          medico: 'Médico',
          especialidad: 'Terapia',
          fecha: DateTime(2026, 10, 5, 10),
        ),
      ),
    );

    expect(find.text('Ver detalles clínicos'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'El colapsable expandido muestra los 4 ítems cuando todos tienen texto',
    (tester) async {
      await tester.pumpWidget(tarjeteDe(consultaLlena()));

      await tester.tap(find.text('Ver detalles clínicos'));
      await tester.pumpAndSettle();

      expect(find.text('MOTIVO DE LA CONSULTA'), findsOneWidget);
      expect(find.text('DIAGNÓSTICO'), findsOneWidget);
      expect(find.text('TRATAMIENTO INDICADO'), findsOneWidget);
      expect(find.text('INSTRUCCIONES DE SEGUIMIENTO'), findsOneWidget);
      expect(
        find.text('Consulta de seguimiento de bienestar general.'),
        findsOneWidget,
      );
      expect(find.text('Evolución favorable.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Con campos parciales solo se presentan los ítems condicionales',
    (tester) async {
      await tester.pumpWidget(tarjeteDe(consultaParcial()));

      await tester.tap(find.text('Ver detalles clínicos'));
      await tester.pumpAndSettle();

      expect(find.text('MOTIVO DE LA CONSULTA'), findsOneWidget);
      expect(find.text('DIAGNÓSTICO'), findsOneWidget);
      expect(find.text('TRATAMIENTO INDICADO'), findsNothing);
      expect(find.text('INSTRUCCIONES DE SEGUIMIENTO'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Texto multilínea mantiene los saltos de línea (pre-line)',
      (tester) async {
    await tester.pumpWidget(
      tarjeteDe(
        ConsultaClinica(
          id: 'cons-ml',
          pacienteId: 'pac-01',
          medico: 'Médico',
          especialidad: 'Terapia',
          fecha: DateTime(2026, 10, 5, 10),
          instrucciones: 'Línea una.\nLínea dos.',
        ),
      ),
    );

    await tester.tap(find.text('Ver detalles clínicos'));
    await tester.pumpAndSettle();

    expect(find.text('Línea una.\nLínea dos.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('La tarjeta no se desborda a 320px (ni abierta)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(tarjeteDe(consultaLlena()));

    await tester.tap(find.text('Ver detalles clínicos'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  group('iconoPorEspecialidad (mapeo del mockup, F1)', () {
    test('oftalm → ojo (visibility)', () {
      expect(
        iconoPorEspecialidad('Oftalmología'),
        Icons.visibility,
      );
    });
    test('psico y psiqui → corazón-diálogo (volunteer_activism)', () {
      expect(iconoPorEspecialidad('Psicología'), Icons.volunteer_activism);
      expect(iconoPorEspecialidad('Psiquiatría'), Icons.volunteer_activism);
    });
    test('pediat → globo-corazón (child_care)', () {
      expect(iconoPorEspecialidad('Pediatría'), Icons.child_care);
    });
    test('uro → monitor_heart', () {
      expect(iconoPorEspecialidad('Urología'), Icons.monitor_heart);
    });
    test('cardio → corazón (favorite)', () {
      expect(iconoPorEspecialidad('Cardiología'), Icons.favorite);
    });
    test('default → clipboard', () {
      expect(iconoPorEspecialidad('Terapia'), Icons.assignment);
      expect(iconoPorEspecialidad('Cosmetología'), Icons.assignment);
      expect(iconoPorEspecialidad(''), Icons.assignment);
    });
    test('la comparación no distingue mayúsculas', () {
      expect(
        iconoPorEspecialidad('oftalmología clínica'),
        Icons.visibility,
      );
      expect(iconoPorEspecialidad('CARDIOLOGÍA'), Icons.favorite);
    });
    test('psico tiene prioridad sobre pediat (orden del script.js)', () {
      // El orden de includes del mock define prioridad: psico antes
      // que pediat en "Psicología pediátrica".
      expect(iconoPorEspecialidad('Psicología pediátrica'), Icons.volunteer_activism);
    });
  });

  testWidgets('Insignia "Realizada" es reutilizable y muestra el verde',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(body: Center(child: insigniaRealizada())),
      ),
    );

    expect(find.text('Realizada'), findsOneWidget);
    // Fondo del token de éxito (no hardcodeado en la vista).
    final contenedor = tester.widget<Container>(
      find.widgetWithText(Container, 'Realizada'),
    );
    expect((contenedor.decoration as BoxDecoration).color, AppTheme.fondoInsigniaExito);
    expect(tester.takeException(), isNull);
  });
}
