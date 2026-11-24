// Tests de los mapeos DTO → ConsultaClinica (plan Móvil 7 §6 M1/§5.2,
// RF-12 y RF-13): los shapes son los REALES del backend leído 04/11
// (ficha F1):
//   ConsultaResumenDTO(Long id, LocalDate fecha, String nombreMedico,
//                      String especialidad, String diagnostico)
//   ConsultaDetalleDTO(Long id, Long reservaId, LocalDate fecha,
//                      MedicoResumen{id, nombre, apellido} medico,
//                      EspecialidadDTO{id, nombre, descripcion,
//                      requierePase} especialidad, String motivoConsulta,
//                      String diagnostico, String tratamientoIndicado,
//                      String instruccionesSeguimiento, String otrosDatos)
// Jackson serializa los componentes camelCase tal cual, así que las
// claves del JSON de prueba son las de los records.
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/consulta_clinica.dart';

/// JSON del renglón RF-12 (shape real; Long llega por num del JSON).
Map<String, Object?> resumenJson({
  Object? id = 101,
  Object? fecha = '2024-11-02',
  Object? nombreMedico = 'Dra. Elena Vignolo',
  Object? especialidad = 'Cardiología',
  Object? diagnostico = 'Evolución favorable.',
}) =>
    {
      'id': id,
      'fecha': fecha,
      'nombreMedico': nombreMedico,
      'especialidad': especialidad,
      'diagnostico': diagnostico,
    };

/// JSON del detalle RF-13 (shape real: médico/especialidad anidados).
Map<String, Object?> detalleJson({
  Object? id = 101,
  Object? reservaId = 77,
  Object? fecha = '2024-11-02',
  Object? medico = const <String, Object?>{
    'id': 5,
    'nombre': 'Orlando',
    'apellido': 'Fernández',
  },
  Object? especialidad = const <String, Object?>{
    'id': 1,
    'nombre': 'Terapia',
    'descripcion': 'Consulta del runner 1',
    'requierePase': false,
  },
  Object? motivoConsulta = 'Consulta de seguimiento.',
  Object? diagnostico = 'Evolución favorable.',
  Object? tratamientoIndicado = 'Continuar pautas de sueño.',
  Object? instruccionesSeguimiento = 'Control en 30 días.',
  Object? otrosDatos = 'Observaciones adicionales del profesional.',
}) =>
    {
      'id': id,
      'reservaId': reservaId,
      'fecha': fecha,
      'medico': medico,
      'especialidad': especialidad,
      'motivoConsulta': motivoConsulta,
      'diagnostico': diagnostico,
      'tratamientoIndicado': tratamientoIndicado,
      'instruccionesSeguimiento': instruccionesSeguimiento,
      'otrosDatos': otrosDatos,
    };

void main() {
  group('ConsultaClinica.desdeConsultaResumenDto (RF-12, §5.2)', () {
    test('Shape REAL de ConsultaResumenDTO mapea completo', () {
      final consulta = ConsultaClinica.desdeConsultaResumenDto(resumenJson());

      expect(consulta.id, '101'); // Long → String (la UI jamás lo inventa)
      expect(consulta.fecha, DateTime(2024, 11, 2)); // LocalDate → local
      expect(consulta.traeHora, isFalse); // fecha part-date (§5.2)
      expect(consulta.medico, 'Dra. Elena Vignolo'); // resuelto backend
      expect(consulta.especialidad, 'Cardiología');
      expect(consulta.diagnostico, 'Evolución favorable.');
      // El resumen NO trae los demás clínicos: null SIEMPRE (no inventa).
      expect(consulta.motivo, isNull);
      expect(consulta.tratamiento, isNull);
      expect(consulta.instrucciones, isNull);
      // §5.2: el DTO no trae pacienteId — nadie lo lee del listado.
      expect(consulta.pacienteId, '');
      expect(consulta.tieneDetallesClinicos, isTrue); // solo diagnóstico
    });

    test('El id tolera num y String (Long en JSON y passthrough)', () {
      final porNumero = ConsultaClinica.desdeConsultaResumenDto(
        resumenJson(id: 74921),
      );
      final porTexto = ConsultaClinica.desdeConsultaResumenDto(
        resumenJson(id: 'MS-74921'),
      );

      expect(porNumero.id, '74921');
      expect(porTexto.id, 'MS-74921');
    });

    test('la fecha «yyyy-MM-dd» queda con la SENTINEL 00:00 (sin hora '
        'inventada, §5.2)', () {
      final consulta = ConsultaClinica.desdeConsultaResumenDto(resumenJson());
      expect(consulta.fecha.hour, 0); // sentinel del part-date
      expect(consulta.fecha.minute, 0);
      expect(consulta.fecha.year, 2024);
      expect(consulta.fecha.month, 11);
      expect(consulta.fecha.day, 2);
    });

    test('fecha no parseable → ArgumentError', () {
      expect(
        () => ConsultaClinica.desdeConsultaResumenDto(
          resumenJson(fecha: '02-11-2024'),
        ),
        throwsArgumentError,
      );
    });

    test('id ausente → ArgumentError (núcleo de la tarjeta)', () {
      expect(
        () => ConsultaClinica.desdeConsultaResumenDto(resumenJson(id: null)),
        throwsArgumentError,
      );
    });

    test('nombreMedico null/vacío cae a «Médico» (mismo criterio del '
        'desdeJson vigente)', () {
      final nulo = ConsultaClinica.desdeConsultaResumenDto(
        resumenJson(nombreMedico: null),
      );
      final vacio = ConsultaClinica.desdeConsultaResumenDto(
        resumenJson(nombreMedico: '   '),
      );

      expect(nulo.medico, 'Médico');
      expect(vacio.medico, 'Médico');
    });

    test('especialidad null/vacía cae a «Consulta Médica»', () {
      final nula = ConsultaClinica.desdeConsultaResumenDto(
        resumenJson(especialidad: null),
      );
      final vacia = ConsultaClinica.desdeConsultaResumenDto(
        resumenJson(especialidad: ''),
      );

      expect(nula.especialidad, 'Consulta Médica');
      expect(vacia.especialidad, 'Consulta Médica');
    });

    test('diagnostico tolera null/vacíos/blanks (campoClinico-trim)', () {
      final nulo = ConsultaClinica.desdeConsultaResumenDto(
        resumenJson(diagnostico: null),
      );
      final vacio = ConsultaClinica.desdeConsultaResumenDto(
        resumenJson(diagnostico: ''),
      );
      final blanks = ConsultaClinica.desdeConsultaResumenDto(
        resumenJson(diagnostico: '   '),
      );

      expect(nulo.diagnostico, isNull);
      expect(vacio.diagnostico, isNull);
      expect(blanks.diagnostico, isNull);
      expect(nulo.tieneDetallesClinicos, isFalse);
    });
  });

  group('ConsultaClinica.desdeConsultaDetalleDto (RF-13, §5.2)', () {
    test('Shape REAL de ConsultaDetalleDTO mapea campo a campo', () {
      final consulta = ConsultaClinica.desdeConsultaDetalleDto(detalleJson());

      expect(consulta.id, '101');
      expect(consulta.traeHora, isFalse); // SIEMPRE LocalDate (§5.2)
      expect(consulta.fecha, DateTime(2024, 11, 2));
      // MedicoResumen{id, nombre, apellido} → «nombre apellido».
      expect(consulta.medico, 'Orlando Fernández');
      // EspecialidadDTO{nombre} nested → el nombre.
      expect(consulta.especialidad, 'Terapia');
      // Campos clínicos campo-a-campo (tolerantes).
      expect(consulta.motivo, 'Consulta de seguimiento.');
      expect(consulta.diagnostico, 'Evolución favorable.');
      expect(consulta.tratamiento, 'Continuar pautas de sueño.');
      expect(consulta.instrucciones, 'Control en 30 días.');
      expect(consulta.tieneDetallesClinicos, isTrue);
      // §5.2: nadie lee pacienteId (sin inventar).
      expect(consulta.pacienteId, '');
    });

    test('medico en shape PLANO (String) también se tolera', () {
      final consulta = ConsultaClinica.desdeConsultaDetalleDto(
        detalleJson(medico: 'Dr. Orlando Fernández'),
      );

      expect(consulta.medico, 'Dr. Orlando Fernández');
    });

    test('medico anidado tolera partes faltantes SIN inventar (nombre y/o '
        'apellido null/vacíos)', () {
      final soloNombre = ConsultaClinica.desdeConsultaDetalleDto(
        detalleJson(medico: {'id': 5, 'nombre': 'Elena', 'apellido': null}),
      );
      final soloApellido = ConsultaClinica.desdeConsultaDetalleDto(
        detalleJson(medico: {'id': 5, 'nombre': null, 'apellido': 'Castro'}),
      );
      final vacio = ConsultaClinica.desdeConsultaDetalleDto(
        detalleJson(medico: {'id': 5, 'nombre': null, 'apellido': null}),
      );

      expect(soloNombre.medico, 'Elena');
      expect(soloApellido.medico, 'Castro');
      expect(vacio.medico, 'Médico'); // fallback del modelo (§5.2)
    });

    test('medico ausente cae a «Médico»; especialidad ausente a «Consulta '
        'Médica»', () {
      final consulta = ConsultaClinica.desdeConsultaDetalleDto(
        detalleJson(medico: null, especialidad: null),
      );

      expect(consulta.medico, 'Médico');
      expect(consulta.especialidad, 'Consulta Médica');
    });

    test('campos clínicos null/vacíos/blanks quedan null y tieneDetalles=false',
        () {
      final consulta = ConsultaClinica.desdeConsultaDetalleDto(
        detalleJson(
          motivoConsulta: null,
          diagnostico: '',
          tratamientoIndicado: '   ',
          instruccionesSeguimiento: null,
          otrosDatos: ' ',
        ),
      );

      expect(consulta.motivo, isNull);
      expect(consulta.diagnostico, isNull);
      expect(consulta.tratamiento, isNull);
      expect(consulta.instrucciones, isNull);
      expect(consulta.otrosDatos, isNull);
      expect(consulta.tieneDetallesClinicos, isFalse);
    });

    test('otrosDatos (observaciones opcionales) se mapea; reservaId no', () {
      final consulta = ConsultaClinica.desdeConsultaDetalleDto(
        detalleJson(otrosDatos: '  Paciente fumador.  ', reservaId: 99),
      );

      expect(consulta.otrosDatos, 'Paciente fumador.');
      expect(consulta.motivo, 'Consulta de seguimiento.');
      expect(consulta.id, '101'); // el reservaId no tapó al id
    });

    test('solo con otrosDatos la consulta tiene detalles clínicos', () {
      final consulta = ConsultaClinica.desdeConsultaDetalleDto(
        detalleJson(
          motivoConsulta: null,
          diagnostico: null,
          tratamientoIndicado: null,
          instruccionesSeguimiento: null,
          otrosDatos: 'Trae estudios previos.',
        ),
      );

      expect(consulta.tieneDetallesClinicos, isTrue);
    });

    test('fecha/id faltantes → ArgumentError (igual criterio que desdeJson)', () {
      expect(
        () => ConsultaClinica.desdeConsultaDetalleDto(
          detalleJson(id: null),
        ),
        throwsArgumentError,
      );
      expect(
        () => ConsultaClinica.desdeConsultaDetalleDto(
          detalleJson(fecha: 'jueves'),
        ),
        throwsArgumentError,
      );
    });

    test('sin campos clínicos con médico plano: el modelo queda coherente ('
        'traeHora false)', () {
      final consulta = ConsultaClinica.desdeConsultaDetalleDto(
        detalleJson(
          medico: 'Lic. Sofía Castro',
          especialidad: 'Psicología',
          motivoConsulta: null,
          diagnostico: null,
          tratamientoIndicado: null,
          instruccionesSeguimiento: null,
          otrosDatos: null,
        ),
      );

      expect(consulta.medico, 'Lic. Sofía Castro');
      expect(consulta.especialidad, 'Psicología');
      expect(consulta.tieneDetallesClinicos, isFalse);
      expect(consulta.traeHora, isFalse);
    });
  });
}
