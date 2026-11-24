import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/catalogos.dart';
import 'package:medisync/domain/models/pase_consulta.dart';

void main() {
  group('vencimientoPorMeses (mismo cálculo que el backend)', () {
    test('suma los meses a la fecha', () {
      expect(
        vencimientoPorMeses(DateTime(2026, 11, 18), 1),
        DateTime(2026, 12, 18),
      );
      expect(
        vencimientoPorMeses(DateTime(2026, 11, 18), 12),
        DateTime(2027, 11, 18),
      );
    });

    test('si el día no existe en el mes, usa el último día del mes', () {
      expect(
        vencimientoPorMeses(DateTime(2027, 1, 31), 1),
        DateTime(2027, 2, 28),
      );
      expect(
        vencimientoPorMeses(DateTime(2027, 8, 31), 1),
        DateTime(2027, 9, 30),
      );
      expect(
        vencimientoPorMeses(DateTime(2028, 2, 29), 12),
        DateTime(2029, 2, 28),
      );
    });

    test('descarta la hora', () {
      expect(
        vencimientoPorMeses(DateTime(2026, 11, 18, 23, 59), 2),
        DateTime(2027, 1, 18),
      );
    });
  });

  test('PaseSolicitado manda los meses y calcula el vencimiento a mostrar', () {
    final pase = PaseSolicitado(
      especialidad: const Especialidad(
        id: 4,
        nombre: 'Neurología',
        descripcion: '',
        requierePase: true,
      ),
      mesesVigencia: 3,
      tipo: TipoPase.derivacion,
      hoy: DateTime(2026, 11, 30),
    );

    expect(pase.toJson(), {'especialidadId': 4, 'mesesVigencia': 3});
    expect(pase.vencimiento, DateTime(2027, 2, 28));
  });

  test('textoMeses', () {
    expect(textoMeses(1), '1 mes');
    expect(textoMeses(6), '6 meses');
  });
}
