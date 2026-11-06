import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/ui/componentes/selector_hora_media.dart';

/// Monta un botón que abre el selector y guarda lo que devuelve.
Future<List<TimeOfDay?>> _montar(
  WidgetTester tester, {
  TimeOfDay? horaInicial,
}) async {
  final resultados = <TimeOfDay?>[];
  // Pantalla de escritorio: el diálogo completo entra sin scroll.
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => resultados.add(
            await mostrarSelectorHoraMedia(
              context: context,
              horaInicial: horaInicial,
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return resultados;
}

String _textoDe(WidgetTester tester, Key clave) => tester
    .widget<Text>(
      find.descendant(of: find.byKey(clave), matching: find.byType(Text)),
    )
    .data!;

Future<void> _aceptar(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('selector-hora-aceptar')));
  await tester.pumpAndSettle();
}

void main() {
  group('SelectorHoraMedia', () {
    testWidgets('la esfera rotula 12, 1 … 11 en AM y PM; el visor va en 24 h', (
      tester,
    ) async {
      await _montar(tester);
      String esperado(int hora) => hora % 12 == 0 ? '12' : '${hora % 12}';
      for (var hora = 0; hora < 12; hora++) {
        expect(_textoDe(tester, Key('selector-hora-$hora')), esperado(hora));
      }
      await tester.tap(find.byKey(const Key('selector-pm')));
      await tester.pumpAndSettle();
      for (var hora = 12; hora < 24; hora++) {
        expect(_textoDe(tester, Key('selector-hora-$hora')), esperado(hora));
      }
      await tester.tap(find.byKey(const Key('selector-hora-14')));
      await tester.pumpAndSettle();
      expect(_textoDe(tester, const Key('visor-horas')), '14');
    });

    testWidgets('en AM la esfera elige 00–11 y en PM 12–23', (tester) async {
      await _montar(tester);
      for (var hora = 0; hora < 12; hora++) {
        expect(find.byKey(Key('selector-hora-$hora')), findsOneWidget);
        expect(find.byKey(Key('selector-hora-${hora + 12}')), findsNothing);
      }
      await tester.tap(find.byKey(const Key('selector-pm')));
      await tester.pumpAndSettle();
      for (var hora = 12; hora < 24; hora++) {
        expect(find.byKey(Key('selector-hora-$hora')), findsOneWidget);
        expect(find.byKey(Key('selector-hora-${hora - 12}')), findsNothing);
      }
    });

    testWidgets('el switch AM/PM conserva la posición (09 ↔ 21)', (
      tester,
    ) async {
      await _montar(tester);
      expect(_textoDe(tester, const Key('visor-horas')), '09');
      await tester.tap(find.byKey(const Key('selector-pm')));
      await tester.pumpAndSettle();
      expect(_textoDe(tester, const Key('visor-horas')), '21');
      await tester.tap(find.byKey(const Key('selector-am')));
      await tester.pumpAndSettle();
      expect(_textoDe(tester, const Key('visor-horas')), '09');
    });

    testWidgets('una hora inicial de la tarde abre en PM', (tester) async {
      await _montar(tester, horaInicial: const TimeOfDay(hour: 18, minute: 0));
      expect(find.byKey(const Key('selector-hora-18')), findsOneWidget);
      expect(find.byKey(const Key('selector-hora-6')), findsNothing);
    });

    testWidgets('los minutos son dos botones: sólo 00 y 30', (tester) async {
      await _montar(tester);
      expect(find.byKey(const Key('selector-minuto-0')), findsOneWidget);
      expect(find.byKey(const Key('selector-minuto-30')), findsOneWidget);
      expect(find.byKey(const Key('selector-minuto-15')), findsNothing);
      expect(find.byKey(const Key('selector-minuto-45')), findsNothing);
      // «45» no es hora ni minuto válido: no aparece en ningún lado.
      expect(find.text('45'), findsNothing);
    });

    testWidgets('PM + 02 + 30 devuelve 14:30', (tester) async {
      final resultados = await _montar(tester);
      await tester.tap(find.byKey(const Key('selector-pm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('selector-hora-14')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('selector-minuto-30')));
      await tester.pumpAndSettle();
      expect(_textoDe(tester, const Key('visor-horas')), '14');
      expect(_textoDe(tester, const Key('visor-minutos')), '30');
      await _aceptar(tester);
      expect(resultados.single, const TimeOfDay(hour: 14, minute: 30));
    });

    testWidgets('en AM tocar el 03 devuelve 03:00', (tester) async {
      final resultados = await _montar(tester);
      await tester.tap(find.byKey(const Key('selector-hora-3')));
      await tester.pumpAndSettle();
      await _aceptar(tester);
      expect(resultados.single, const TimeOfDay(hour: 3, minute: 0));
    });

    testWidgets('cancelar devuelve null', (tester) async {
      final resultados = await _montar(tester);
      await tester.tap(find.text(SelectorHoraMedia.botonCancelar));
      await tester.pumpAndSettle();
      expect(resultados.single, isNull);
    });

    testWidgets(
      'una hora inicial desalineada se lleva a la media hora anterior',
      (tester) async {
        final resultados = await _montar(
          tester,
          horaInicial: const TimeOfDay(hour: 10, minute: 45),
        );
        await _aceptar(tester);
        expect(resultados.single, const TimeOfDay(hour: 10, minute: 30));
      },
    );
  });
}
