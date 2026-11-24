import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart';

/// Literal del brief F2 (CU 4.2): `PreviewSuspensionDTO` con una reserva
/// afectada (el preview viaja con body escalar `"TEMPORAL"` y esta respuesta).
const jsonPreview = <String, Object?>{
  'turno': {
    'id': 51,
    'diaSemana': 'LUNES',
    'horaInicio': '09:00:00',
    'horaFin': '12:00:00',
    'medicoId': 17,
    'especialidadId': 4,
    'consultorioId': 2,
    'capacidadMaxima': 12,
    'estado': 'HABILITADO',
  },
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
};

/// Ítem de `reservasAfectadas` del mismo literal (`ReservaDeTurnoDTO`).
const jsonReserva = <String, Object?>{
  'reservaId': 301,
  'numeroEnTurno': 1,
  'nombrePaciente': 'Ana Pérez',
  'cedulaPaciente': '12345678',
  'estado': 'RESERVADO',
  'pacienteId': 90,
};

void main() {
  group('PreviewSuspension.fromJson', () {
    test(
      'mapea el literal del brief (turno, tipo, fecha, huella y reservas)',
      () {
        final preview = PreviewSuspension.fromJson(jsonPreview);

        expect(preview.turno.id, 51);
        expect(preview.turno.diaSemana, DiaSemana.LUNES);
        expect(preview.turno.horaInicio, '09:00:00');
        expect(preview.turno.horaFin, '12:00:00');
        expect(preview.turno.medicoId, 17);
        expect(preview.turno.especialidadId, 4);
        expect(preview.turno.consultorioId, 2);
        expect(preview.turno.capacidadMaxima, 12);
        expect(preview.turno.estado, EstadoTurno.HABILITADO);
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

    test('sin reservas afectadas → lista vacía (paso 4.1A)', () {
      final preview = PreviewSuspension.fromJson({
        ...jsonPreview,
        'huellaReservasConfirmadas': null,
        'reservasAfectadas': <Object?>[],
      });

      expect(preview.reservasAfectadas, isEmpty);
      expect(preview.fechaEntradaEnVigor, '2026-10-26');
      expect(preview.huellaReservasConfirmadas, isNull);
    });
  });

  group('ReservaDeTurno.fromJson', () {
    test('mapea el literal del brief', () {
      final reserva = ReservaDeTurno.fromJson(jsonReserva);

      expect(reserva.reservaId, 301);
      expect(reserva.numeroEnTurno, 1);
      expect(reserva.nombrePaciente, 'Ana Pérez');
      expect(reserva.cedulaPaciente, '12345678');
      expect(reserva.estado, EstadoReserva.RESERVADO);
      expect(reserva.pacienteId, 90);
    });
  });

  group('EstadoReserva.desdeJson', () {
    test('reconoce los 3 estados del backend con su etiqueta', () {
      expect(EstadoReserva.desdeJson('RESERVADO').etiqueta, 'Reservado');
      expect(EstadoReserva.desdeJson('CANCELADO').etiqueta, 'Cancelado');
      expect(EstadoReserva.desdeJson('EMITIDO').etiqueta, 'Emitido');
      expect(EstadoReserva.desdeJson('EXPIRADO').etiqueta, 'Expirado');
    });

    test('valor desconocido → ArgumentError con el mensaje exacto', () {
      expect(
        () => EstadoReserva.desdeJson('CONFIRMADA'),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.message,
            'message',
            'EstadoReserva no reconocido: CONFIRMADA',
          ),
        ),
      );
    });
  });
}
