import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/consulta_clinica.dart';

void main() {
  /// JSON literal de la consulta demo cons-01 (`consultas.js`, F2).
  Map<String, Object?> jsonCompleto({String fechaISO = '2026-09-24T10:30:00'}) =>
      {
        'id': 'cons-01',
        'pacienteId': 'pac-01',
        'pacienteNombre': 'Paciente demo',
        'pacienteCedula': '4.821.934-2',
        'medicoId': 'med-01',
        'medicoNombre': 'Dr. Orlando Fernández',
        'especialidad': 'Terapia',
        'fechaISO': fechaISO,
        'motivo': 'Consulta de seguimiento de bienestar general.',
        'diagnostico': 'Evolución favorable.',
        'tratamiento': 'Continuar con pautas de higiene de sueño.',
        'instrucciones': 'Próximo control programado en 30 días.',
        'notificado': true,
      };

  group('ConsultaClinica · constructor y campos opcionales', () {
    test('Los 4 campos clínicos presentes marcan tieneDetallesClinicos', () {
      final consulta = ConsultaClinica(
        id: 'cons-01',
        pacienteId: 'pac-01',
        medico: 'Dr. Orlando Fernández',
        especialidad: 'Terapia',
        fecha: DateTime(2026, 9, 24, 10, 30),
        motivo: 'motivo',
        diagnostico: 'diagnóstico',
        tratamiento: 'tratamiento',
        instrucciones: 'instrucciones',
      );

      expect(consulta.tieneDetallesClinicos, isTrue);
    });

    test('Sin campos clínicos no hay colapsable (tieneDetallesClinicos false)', () {
      final consulta = ConsultaClinica(
        id: 'cons-04',
        pacienteId: 'pac-01',
        medico: 'Médico',
        especialidad: 'Consulta médica',
        fecha: DateTime(2026, 9, 10, 9),
      );

      expect(consulta.motivo, isNull);
      expect(consulta.diagnostico, isNull);
      expect(consulta.tratamiento, isNull);
      expect(consulta.instrucciones, isNull);
      expect(consulta.tieneDetallesClinicos, isFalse);
    });

    test('Con cualquier campo no vacío alcanza para el colapsable', () {
      final consulta = ConsultaClinica(
        id: 'cons-05',
        pacienteId: 'pac-01',
        medico: 'Médico',
        especialidad: 'Oftalmología',
        fecha: DateTime(2026, 9, 10, 9),
        diagnostico: 'Solo diagnóstico',
      );

      expect(consulta.tieneDetallesClinicos, isTrue);
    });

    test('Un campo de blanks ("   ") cuenta como vacío', () {
      final consulta = ConsultaClinica(
        id: 'cons-06',
        pacienteId: 'pac-01',
        medico: 'Médico',
        especialidad: 'Terapia',
        fecha: DateTime(2026, 9, 10, 9),
        motivo: '   ',
      );

      expect(consulta.tieneDetallesClinicos, isFalse);
    });
  });

  group('ConsultaClinica.desdeJson · parse tolerante del JSON futuro', () {
    test('El JSON literal del mockup mapea todos los campos', () {
      final consulta = ConsultaClinica.desdeJson(jsonCompleto());

      expect(consulta.id, 'cons-01');
      expect(consulta.pacienteId, 'pac-01');
      expect(consulta.medico, 'Dr. Orlando Fernández');
      expect(consulta.especialidad, 'Terapia');
      expect(consulta.fecha, DateTime(2026, 9, 24, 10, 30));
      expect(consulta.motivo, 'Consulta de seguimiento de bienestar general.');
      expect(consulta.diagnostico, 'Evolución favorable.');
      expect(consulta.tratamiento, 'Continuar con pautas de higiene de sueño.');
      expect(consulta.instrucciones, 'Próximo control programado en 30 días.');
      expect(consulta.tieneDetallesClinicos, isTrue);
    });

    test('Campos clínicos null/vacíos quedan null y no rompen el parseo', () {
      final json = {
        ...jsonCompleto(),
        'motivo': null,
        'diagnostico': '',
        'tratamiento': '   ',
        'instrucciones': null,
      };

      final consulta = ConsultaClinica.desdeJson(json);

      expect(consulta.motivo, isNull);
      expect(consulta.diagnostico, isNull);
      expect(consulta.tratamiento, isNull);
      expect(consulta.instrucciones, isNull);
      expect(consulta.tieneDetallesClinicos, isFalse);
    });

    test('Acepta el DateTime ya parseado como fecha alternativo', () {
      final json = {...jsonCompleto(), 'fechaISO': null, 'fecha': DateTime(2026, 9, 24, 10, 30)};

      final consulta = ConsultaClinica.desdeJson(json);

      expect(consulta.fecha, DateTime(2026, 9, 24, 10, 30));
    });

    test('Sin medicoNombre cae a "medico" y luego a "Médico" (mockup)', () {
      final sinNombre = ConsultaClinica.desdeJson({
        ...jsonCompleto(),
        'medicoNombre': null,
        'medico': 'Alias del médico',
      });
      final soloFallback = ConsultaClinica.desdeJson({
        ...jsonCompleto(),
        'medicoNombre': null,
        'medico': null,
      });

      expect(sinNombre.medico, 'Alias del médico');
      expect(soloFallback.medico, 'Médico');
    });

    test('Sin especialidad cae a "Consulta Médica" (mockup)', () {
      final consulta = ConsultaClinica.desdeJson({
        ...jsonCompleto(),
        'especialidad': null,
      });

      expect(consulta.especialidad, 'Consulta médica');
    });

    test('Faltan id y fechaISO (claves esenciales) → ArgumentError', () {
      expect(
        () => ConsultaClinica.desdeJson({...jsonCompleto()..remove('id')}),
        throwsArgumentError,
      );
      expect(
        () => ConsultaClinica.desdeJson({...jsonCompleto()..remove('fechaISO')}),
        throwsArgumentError,
      );
    });

    test('fechaISO no parseable → ArgumentError', () {
      expect(
        () => ConsultaClinica.desdeJson(
          jsonCompleto(fechaISO: 'no-es-una-fecha'),
        ),
        throwsArgumentError,
      );
    });

    test('pacienteId ausente cae a texto vacío sin romper', () {
      final consulta = ConsultaClinica.desdeJson({
        ...jsonCompleto()..remove('pacienteId'),
      });

      expect(consulta.pacienteId, '');
      expect(consulta.id, 'cons-01');
    });
  });

  group('ConsultaClinica · traeHora (plan Móvil 7 M1, §5.2)', () {
    test('El DEFAULT es true: el parse vigente (y los seeds demo) no '
        'cambian — la demo sigue mostrando «Fecha y Hora»', () {
      final delJson = ConsultaClinica.desdeJson(jsonCompleto());
      final directo = ConsultaClinica(
        id: 'x',
        pacienteId: 'pac-01',
        medico: 'Médico',
        especialidad: 'Terapia',
        fecha: DateTime(2026, 11, 1, 8),
      );

      expect(delJson.traeHora, isTrue);
      expect(directo.traeHora, isTrue);
    });

    test('Si el JSON manda traeHora como bool, lo respeta (tolerante)', () {
      expect(
        ConsultaClinica.desdeJson({...jsonCompleto(), 'traeHora': false})
            .traeHora,
        isFalse,
      );
      expect(
        ConsultaClinica.desdeJson({...jsonCompleto(), 'traeHora': true})
            .traeHora,
        isTrue,
      );
      // No-bool (o ausente) → default true (parada tolerante, sin romper).
      expect(
        ConsultaClinica.desdeJson({...jsonCompleto(), 'traeHora': 'no'})
            .traeHora,
        isTrue,
      );
    });
  });
}
