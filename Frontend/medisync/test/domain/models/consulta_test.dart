import 'package:flutter_test/flutter_test.dart';
import 'package:medisync/domain/models/consulta.dart';

void main() {
  group('Consulta.fromJson', () {
    test('decodifica correctamente un payload completo de consulta', () {
      final json = {
        'id': 3,
        'pacienteId': 4,
        'medicoId': 2,
        'especialidadId': 1,
        'fecha': '2026-10-22',
        'motivoConsulta': 'Dolor de pecho',
        'diagnostico': 'Angina de pecho',
        'tratamientoIndicado': 'Reposo y medicación',
        'instruccionesSeguimiento': 'Control en 15 días',
        'otrosDatos': 'Sin antecedentes quirúrgicos',
        'realizada': true,
      };

      final consulta = Consulta.fromJson(json);

      expect(consulta.id, 3);
      expect(consulta.pacienteId, 4);
      expect(consulta.medicoId, 2);
      expect(consulta.especialidadId, 1);
      expect(consulta.fecha, '2026-10-22');
      expect(consulta.motivoConsulta, 'Dolor de pecho');
      expect(consulta.diagnostico, 'Angina de pecho');
      expect(consulta.tratamientoIndicado, 'Reposo y medicación');
      expect(consulta.instruccionesSeguimiento, 'Control en 15 días');
      expect(consulta.otrosDatos, 'Sin antecedentes quirúrgicos');
      expect(consulta.realizada, isTrue);
    });

    test('decodifica correctamente cuando otrosDatos es null', () {
      final json = {
        'id': 5,
        'pacienteId': 8,
        'medicoId': 2,
        'especialidadId': 3,
        'fecha': '2026-10-25',
        'motivoConsulta': 'Chequeo rutinario',
        'diagnostico': 'Sin patologías detectadas',
        'tratamientoIndicado': 'Mantener hábitos',
        'instruccionesSeguimiento': 'Control anual',
        'otrosDatos': null,
      };

      final consulta = Consulta.fromJson(json);

      expect(consulta.id, 5);
      expect(consulta.otrosDatos, isNull);
      expect(consulta.realizada, isTrue);
    });

    test('lanza FormatException si faltan datos obligatorios', () {
      final jsonInvalido = {
        'id': 1,
        'pacienteId': 2,
        // Falta medicoId
        'especialidadId': 1,
        'fecha': '2026-10-22',
      };

      expect(() => Consulta.fromJson(jsonInvalido), throwsFormatException);
    });
  });
}

