import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart';

void main() {
  // JSON literal del brief F2 (`TurnoDTO` del CU 4.1, con horasDisponibles).
  const turnoJson = {
    'id': 51,
    'diaSemana': 'LUNES',
    'horaInicio': '09:00:00',
    'horaFin': '12:00:00',
    'medicoId': 17,
    'especialidadId': 4,
    'consultorioId': 2,
    'capacidadMaxima': 12,
    'estado': 'HABILITADO',
    'horasDisponibles': ['09:00:00', '09:30:00', '10:00:00', '10:30:00'],
  };

  group('Enums de transporte · nombres EXACTOS del backend', () {
    test(
      'DiaSemana acepta los nombres sin acentos y expone etiquetas con acentos',
      () {
        expect(DiaSemana.desdeJson('LUNES'), DiaSemana.LUNES);
        expect(DiaSemana.LUNES.etiqueta, 'Lunes');
        expect(DiaSemana.desdeJson('MIERCOLES'), DiaSemana.MIERCOLES);
        expect(DiaSemana.MIERCOLES.etiqueta, 'Miércoles');
        expect(DiaSemana.desdeJson('SABADO'), DiaSemana.SABADO);
        expect(DiaSemana.SABADO.etiqueta, 'Sábado');
        expect(DiaSemana.desdeJson('DOMINGO'), DiaSemana.DOMINGO);
        expect(DiaSemana.desdeJson('VIERNES'), DiaSemana.VIERNES);
      },
    );

    test('EstadoTurno acepta los tres estados y muestra su etiqueta', () {
      expect(EstadoTurno.desdeJson('HABILITADO'), EstadoTurno.HABILITADO);
      expect(
        EstadoTurno.desdeJson('SUSPENDIDO_TEMPORAL'),
        EstadoTurno.SUSPENDIDO_TEMPORAL,
      );
      expect(
        EstadoTurno.SUSPENDIDO_TEMPORAL.etiqueta,
        'Suspendido temporalmente',
      );
      expect(
        EstadoTurno.desdeJson('SUSPENDIDO_PERMANENTE'),
        EstadoTurno.SUSPENDIDO_PERMANENTE,
      );
    });

    test('TipoSuspension acepta TEMPORAL y PERMANENTE', () {
      expect(TipoSuspension.desdeJson('TEMPORAL'), TipoSuspension.TEMPORAL);
      expect(TipoSuspension.desdeJson('PERMANENTE'), TipoSuspension.PERMANENTE);
      expect(TipoSuspension.TEMPORAL.etiqueta, 'Temporal');
    });

    test('EstadoReserva acepta los tres estados del código backend', () {
      expect(EstadoReserva.desdeJson('RESERVADO'), EstadoReserva.RESERVADO);
      expect(EstadoReserva.desdeJson('CANCELADO'), EstadoReserva.CANCELADO);
      expect(EstadoReserva.desdeJson('EMITIDO'), EstadoReserva.EMITIDO);
    });

    test(
      'Un valor desconocido lanza ArgumentError (no se inventa un valor)',
      () {
        expect(() => DiaSemana.desdeJson('SÁBADO'), throwsArgumentError);
        expect(() => DiaSemana.desdeJson('DOMINGO '), throwsArgumentError);
        expect(() => EstadoTurno.desdeJson('DISPONIBLE'), throwsArgumentError);
        expect(() => TipoSuspension.desdeJson('PRORROGA'), throwsArgumentError);
        expect(
          () => EstadoReserva.desdeJson('CONFIRMADA'),
          throwsArgumentError,
        );
      },
    );
  });

  group('Turno.fromJson · TurnoDTO del backend', () {
    test(
      'mapea el JSON literal del brief y presenta la franja «09:00 a 12:00»',
      () {
        final turno = Turno.fromJson(turnoJson);

        expect(turno.id, 51);
        expect(turno.diaSemana, DiaSemana.LUNES);
        expect(turno.horaInicio, '09:00:00');
        expect(turno.horaFin, '12:00:00');
        expect(turno.medicoId, 17);
        expect(turno.especialidadId, 4);
        expect(turno.consultorioId, 2);
        expect(turno.capacidadMaxima, 12);
        expect(turno.estado, EstadoTurno.HABILITADO);
        expect(turno.horaInicioCorta, '09:00');
        expect(turno.horaFinCorta, '12:00');
        expect(turno.franja, '09:00 a 12:00');
        expect(turno.horasDisponibles, [
          '09:00:00',
          '09:30:00',
          '10:00:00',
          '10:30:00',
        ]);
        expect(turno.horasDisponiblesCortas, [
          '09:00',
          '09:30',
          '10:00',
          '10:30',
        ]);
      },
    );

    test('mapea cantidadReservas del listado propio del médico', () {
      final turno = Turno.fromJson({...turnoJson, 'cantidadReservas': 5});

      expect(turno.cantidadReservas, 5);
    });

    test('especialidadId ausente (clave omitida) queda en null', () {
      final json = Map<String, Object?>.from(turnoJson)
        ..remove('especialidadId');
      final turno = Turno.fromJson(json);

      expect(turno.especialidadId, isNull);
    });

    test('acepta un turno suspendido temporal con especialidadId null', () {
      final turno = Turno.fromJson({
        'id': 52,
        'diaSemana': 'VIERNES',
        'horaInicio': '08:00:00',
        'horaFin': '11:00:00',
        'medicoId': 18,
        'especialidadId': null,
        'consultorioId': 3,
        'capacidadMaxima': 8,
        'estado': 'SUSPENDIDO_TEMPORAL',
      });

      expect(turno.especialidadId, isNull);
      expect(turno.estado, EstadoTurno.SUSPENDIDO_TEMPORAL);
      expect(turno.franja, '08:00 a 11:00');
    });
  });

  group('Turno.horasDisponibles · parseo tolerante de la grilla (CU 4.1)', () {
    test('con la clave presente la lista queda poblada en la respuesta', () {
      final turno = Turno.fromJson({...turnoJson});

      expect(turno.horasDisponibles, hasLength(4));
      expect(turno.horasDisponibles.first, '09:00:00');
      // Presentación «HH:mm», mismo criterio que `_horaCorta`.
      expect(turno.horasDisponiblesCortas.first, '09:00');
    });

    test(
      'con la clave ausente (backend previo al CU 4.1) queda vacía y no rompe',
      () {
        final json = Map<String, Object?>.from(turnoJson)
          ..remove('horasDisponibles');
        final turno = Turno.fromJson(json);

        expect(turno.horasDisponibles, isEmpty);
        expect(turno.horasDisponiblesCortas, isEmpty);
        // El resto del DTO se sigue parseando igual.
        expect(turno.id, 51);
        expect(turno.capacidadMaxima, 12);
      },
    );

    test('con la clave en null (shape parcial) queda vacía y no rompe', () {
      final json = Map<String, Object?>.from(turnoJson)
        ..['horasDisponibles'] = null;
      final turno = Turno.fromJson(json);

      expect(turno.horasDisponibles, isEmpty);
      expect(turno.horasDisponiblesCortas, isEmpty);
    });

    test('horasDisponiblesCortas convierte «HH:mm:ss» a «HH:mm»', () {
      final turno = Turno.fromJson(const {
        'id': 53,
        'diaSemana': 'MARTES',
        'horaInicio': '09:00:00',
        'horaFin': '12:00:00',
        'medicoId': 18,
        'especialidadId': 2,
        'consultorioId': 10,
        'capacidadMaxima': 6,
        'estado': 'HABILITADO',
        'horasDisponibles': ['09:00:00'],
      });

      expect(turno.horasDisponiblesCortas, ['09:00']);
    });
  });

  group('Serialización de alta y habilitación (records del backend)', () {
    test('toJsonAlta produce exactamente las claves de AltaTurnoRequest', () {
      final turno = Turno.fromJson(turnoJson);
      final json = turno.toJsonAlta();

      expect(
        json,
        {
          'diaSemana': 'LUNES',
          'horaInicio': '09:00:00',
          'horaFin': '12:00:00',
          'medicoId': 17,
          'especialidadId': 4,
          'consultorioId': 2,
        },
        reason:
            'AltaTurnoRequest no trae ni id ni estado ni capacidadMaxima '
            '(D-1: el cupo lo calcula el server).',
      );
      expect(
        json,
        isNot(contains('capacidadMaxima')),
        reason: 'el alta jamás persiste el cupo desde el cliente.',
      );
    });

    test('toJsonHabilitacion produce exactamente las claves de ModificacionTurnoRequest', () {
      final turno = Turno.fromJson(turnoJson);
      final json = turno.toJsonHabilitacion();

      expect(json, {
        'diaSemana': 'LUNES',
        'horaInicio': '09:00:00',
        'horaFin': '12:00:00',
      }, reason: 'ModificacionTurnoRequest solo corrige día y franja.');
    });
  });

  group('DatosFormularioAlta.fromJson · shapes reales del día 0', () {
    test(
      'mapea EspecialidadDTO, ConsultorioDTO (ubicación) y UsuarioDTO (médico)',
      () {
        final datos = DatosFormularioAlta.fromJson({
          'especialidades': [
            {
              'id': 4,
              'nombre': 'Terapia',
              'descripcion': 'Rehabilitación motriz',
              'requierePase': false,
            },
          ],
          'consultorios': [
            {'id': 2, 'numero': 3, 'piso': 1, 'ubicacion': 'Planta baja'},
          ],
          'medicos': [
            {
              'id': 17,
              'cedula': '12345678',
              'nombre': 'Ana',
              'apellido': 'Pérez',
              'email': 'ana.perez@medisync.com',
              'genero': 'FEMENINO',
              'perfil': 'MEDICO',
              'estado': 'ACTIVO',
              'especialidadId': 4,
            },
          ],
        });

        expect(datos.especialidades.single.id, 4);
        expect(datos.especialidades.single.texto, 'Terapia');
        expect(datos.especialidades.single.especialidadId, isNull);
        expect(datos.consultorios.single.texto, 'Consultorio 3');
        expect(datos.consultorios.single.ubicacion, 'Planta baja');
        expect(datos.consultorios.single.numero, 3);
        expect(datos.consultorios.single.piso, 1);
        expect(datos.medicos.single.texto, 'Ana Pérez');
        expect(datos.medicos.single.especialidadId, 4);
      },
    );

    test(
      'consultorio sin ubicación presenta «Consultorio N» (texto del mock-up)',
      () {
        final datos = DatosFormularioAlta.fromJson({
          'especialidades': [],
          'consultorios': [
            {'id': 5, 'numero': 7, 'piso': 2},
          ],
          'medicos': [],
        });

        expect(datos.consultorios.single.id, 5);
        expect(datos.consultorios.single.texto, 'Consultorio 7');
        expect(datos.consultorios.single.numero, 7);
        expect(datos.consultorios.single.piso, 2);
      },
    );
  });

  group('PreviewSuspension.fromJson · literal del brief (CU 4.2)', () {
    test(
      'mapea turno, tipo, fecha en vigor, la huella y la reserva afectada',
      () {
        final preview = PreviewSuspension.fromJson(const {
          'turno': turnoJson,
          'tipo': 'TEMPORAL',
          'fechaEntradaEnVigor': '2026-10-26',
          'huellaReservasConfirmadas': 'huella-de-prueba',
          'reservasAfectadas': [
            {
              'reservaId': 301,
              'numeroEnTurno': 1,
              'nombrePaciente': 'Ana Pérez',
              'cedulaPaciente': '12345678',
              'estado': 'RESERVADO',
              'pacienteId': 90,
            },
          ],
        });

        expect(preview.turno.id, 51);
        expect(preview.tipo, TipoSuspension.TEMPORAL);
        expect(preview.fechaEntradaEnVigor, '2026-10-26');
        expect(preview.huellaReservasConfirmadas, 'huella-de-prueba');
        final reserva = preview.reservasAfectadas.single;
        expect(reserva.reservaId, 301);
        expect(reserva.numeroEnTurno, 1);
        expect(reserva.nombrePaciente, 'Ana Pérez');
        expect(reserva.cedulaPaciente, '12345678');
        expect(reserva.estado, EstadoReserva.RESERVADO);
        expect(reserva.pacienteId, 90);
      },
    );

    test('sin reservas activas futuras: lista vacía y fecha = hoy (4.1A)', () {
      final preview = PreviewSuspension.fromJson(const {
        'turno': turnoJson,
        'tipo': 'PERMANENTE',
        'fechaEntradaEnVigor': '2026-10-20',
        'reservasAfectadas': [],
      });

      expect(preview.reservasAfectadas, isEmpty);
      expect(preview.tipo, TipoSuspension.PERMANENTE);
      expect(preview.huellaReservasConfirmadas, isNull);
    });
  });
}
