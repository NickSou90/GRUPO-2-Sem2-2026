import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/pase_paciente.dart';
import 'package:medisync/ui/estilos/app_theme.dart';
import 'package:medisync/ui/paciente/componentes/aviso_pase_reserva.dart';
import 'package:medisync/ui/paciente/pases/aviso_pases_por_vencer.dart';

PasePaciente _pase({
  int especialidadId = 3,
  String estado = PasePaciente.habilitado,
  bool vigente = true,
  required DateTime vence,
  String especialidad = 'Cardiología',
}) => PasePaciente(
  id: especialidadId,
  especialidadId: especialidadId,
  especialidad: especialidad,
  fechaVencimiento: vence,
  estado: estado,
  vigente: vigente,
);

void main() {
  group('diasSinPaseValido (calendario en morado)', () {
    test('no aplica si la especialidad no exige pase o no hay datos', () {
      expect(
        diasSinPaseValido(requierePase: false, especialidadId: 3, pases: []),
        isNull,
      );
      expect(
        diasSinPaseValido(requierePase: true, especialidadId: 3, pases: null),
        isNull,
      );
    });

    test('los días después del vencimiento quedan sin pase válido', () {
      final sinPase = diasSinPaseValido(
        requierePase: true,
        especialidadId: 3,
        pases: [_pase(vence: DateTime(2026, 11, 25))],
      )!;
      expect(sinPase(DateTime(2026, 11, 20)), isFalse);
      expect(sinPase(DateTime(2026, 11, 25)), isFalse, reason: 'vence ese día');
      expect(sinPase(DateTime(2026, 11, 26)), isTrue);
    });

    test('pase en uso o de otra especialidad no habilita ningún día', () {
      final sinPase = diasSinPaseValido(
        requierePase: true,
        especialidadId: 3,
        pases: [
          _pase(
            vence: DateTime(2026, 12, 31),
            estado: PasePaciente.enUso,
            vigente: false,
          ),
          _pase(especialidadId: 9, vence: DateTime(2026, 12, 31)),
        ],
      )!;
      expect(sinPase(DateTime(2026, 11, 20)), isTrue);
    });
  });

  test('avisoBloqueaReserva solo con certeza de que va a rebotar', () {
    for (final estado in EstadoPaseReserva.values) {
      final bloquea = avisoBloqueaReserva(AvisoPase(estado));
      expect(
        bloquea,
        estado == EstadoPaseReserva.sinPase ||
            estado == EstadoPaseReserva.enUso ||
            estado == EstadoPaseReserva.venceAntes,
        reason: '$estado',
      );
    }
    expect(avisoBloqueaReserva(null), isFalse);
  });

  test('ordenarPorPase: reservables primero, orden estable', () {
    final orden = ordenarPorPase(
      ['A pase', 'B libre', 'C con pase', 'D pase', 'E libre'],
      requierePase: (o) => o.contains('pase'),
      tienePase: (o) => o.startsWith('C'),
    );
    expect(orden, ['B libre', 'C con pase', 'E libre', 'A pase', 'D pase']);
  });

  group('Pases por vencer (aviso del inicio)', () {
    final hoy = DateTime(2026, 11, 18);

    test('solo vigentes que vencen en 7 días, el más próximo primero', () {
      final pases = [
        _pase(especialidadId: 1, vence: DateTime(2026, 11, 25)),
        _pase(especialidadId: 2, vence: DateTime(2026, 11, 19)),
        _pase(especialidadId: 3, vence: DateTime(2026, 11, 26)),
        _pase(
          especialidadId: 4,
          vence: DateTime(2026, 11, 20),
          estado: PasePaciente.enUso,
          vigente: false,
        ),
      ];
      expect(pasesPorVencer(pases, hoy: hoy).map((p) => p.especialidadId), [
        2,
        1,
      ]);
    });

    testWidgets('el aviso dice cuánto falta y ofrece ver los pases', (
      tester,
    ) async {
      var abiertas = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Scaffold(
            body: AvisoPasesPorVencer(
              hoy: hoy,
              onVerPases: () => abiertas++,
              pases: [
                _pase(especialidadId: 1, vence: hoy),
                _pase(
                  especialidadId: 2,
                  especialidad: 'Urología',
                  vence: DateTime(2026, 11, 23),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.textContaining('Cardiología vence hoy'), findsOneWidget);
      expect(
        find.textContaining('Urología vence en 5 días (23/11/2026)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ver mis pases'));
      expect(abiertas, 1);
    });

    testWidgets('sin pases por vencer no ocupa lugar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AvisoPasesPorVencer(
              hoy: hoy,
              pases: [_pase(vence: DateTime(2027, 1, 1))],
            ),
          ),
        ),
      );
      expect(find.byKey(AvisoPasesPorVencer.clave), findsNothing);
    });
  });
}
