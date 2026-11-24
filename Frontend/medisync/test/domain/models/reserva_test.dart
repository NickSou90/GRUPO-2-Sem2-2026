import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/domain/models/reserva.dart';

/// Reserva del 201 (`ReservaDTO` de `POST /api/reservas`, PR #18): el estado
/// viaja con nombres EXACTOS del backend. Fuente: `BRIEF_F3_Frontend_CU2.2.md`.
final reserva201 = <String, Object?>{
  'id': 301,
  'turnoId': 1,
  'fecha': '2026-11-04',
  'numeroEnTurno': 8,
  'estado': 'RESERVADO',
  'medicoId': 1,
  'especialidadId': 1,
  'pacienteId': 90,
};

void main() {
  group('Reserva · parse del 201 (ReservaDTO)', () {
    test('mapea los campos obligatorios del ReservaDTO', () {
      final reserva = Reserva.fromJson(reserva201);

      expect(reserva.id, 301);
      expect(reserva.turnoId, 1);
      expect(reserva.fecha, DateTime.parse('2026-11-04'));
      expect(reserva.numeroEnTurno, 8);
      expect(reserva.estado, EstadoReserva.RESERVADO);
      expect(reserva.medicoId, 1);
      expect(reserva.especialidadId, 1);
      expect(reserva.pacienteId, 90);
    });

    test('los ids de contexto son opcionales (pueden venir null)', () {
      final reserva = Reserva.fromJson(<String, Object?>{
        'id': 302,
        'turnoId': 2,
        'fecha': '2026-11-05',
        'numeroEnTurno': 1,
        'estado': 'EMITIDO',
      });

      expect(reserva.medicoId, isNull);
      expect(reserva.especialidadId, isNull);
      expect(reserva.pacienteId, isNull);
      expect(reserva.estado, EstadoReserva.EMITIDO);
    });

    test('toma la parte local de una fecha con zona si la llegara a traer', () {
      final reserva = Reserva.fromJson(<String, Object?>{
        ...reserva201,
        'fecha': '2026-11-04T00:00:00',
      });

      expect(reserva.fecha, DateTime.parse('2026-11-04T00:00:00'));
    });
  });

  group('Reserva · fallas de parse', () {
    test('estado no reconocido lanza ArgumentError (mapeo único)', () {
      expect(
        () => Reserva.fromJson(<String, Object?>{...reserva201, 'estado': 'ATENDIDA'}),
        throwsArgumentError,
      );
      expect(
        () => Reserva.fromJson(<String, Object?>{...reserva201, 'estado': 'RESERVADA'}),
        throwsArgumentError,
      );
    });
  });

  group('EstadoReserva · transporte exacto + etiquetas de presentación', () {
    test('nombres EXACTOS del backend (transporte = name)', () {
      expect(EstadoReserva.values.map((e) => e.name),
          ['RESERVADO', 'CANCELADO', 'EMITIDO', 'EXPIRADO']);
    });

    test('mapeo único desdeJson acepta los cuatro valores del contrato', () {
      expect(EstadoReserva.desdeJson('RESERVADO'), EstadoReserva.RESERVADO);
      expect(EstadoReserva.desdeJson('CANCELADO'), EstadoReserva.CANCELADO);
      expect(EstadoReserva.desdeJson('EMITIDO'), EstadoReserva.EMITIDO);
      expect(EstadoReserva.desdeJson('EXPIRADO'), EstadoReserva.EXPIRADO);
    });

    test('etiquetas de presentación es-UY (badge del mock)', () {
      expect(EstadoReserva.RESERVADO.etiqueta, 'Confirmada');
      expect(EstadoReserva.CANCELADO.etiqueta, 'Cancelada');
      expect(EstadoReserva.EMITIDO.etiqueta, 'Emitida');
      expect(EstadoReserva.EXPIRADO.etiqueta, 'Expirada');
    });

    test('desdeJson con valor desconocido lanza ArgumentError', () {
      expect(() => EstadoReserva.desdeJson('DISPONIBLE'), throwsArgumentError);
      expect(() => EstadoReserva.desdeJson(''), throwsArgumentError);
    });
  });

  group('DatosPacienteReserva · datos del bloque del ticket', () {
    test('sostiene nombre, cédula y correo provistos por el repo', () {
      const datos = DatosPacienteReserva(
        nombre: 'Romina Oliveira',
        cedula: '4.821.934-2',
        correo: 'paciente@medisync.com',
      );

      expect(datos.nombre, 'Romina Oliveira');
      expect(datos.cedula, '4.821.934-2');
      expect(datos.correo, 'paciente@medisync.com');
    });
  });
}
