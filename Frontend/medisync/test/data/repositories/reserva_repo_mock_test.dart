import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/datos_demo_paciente.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/reserva_paciente.dart';

void main() {
  // Reloj fijo: domingo 1/11/2026 a las 08:00 (el "hoy" de la demo).
  final ahoraFija = DateTime(2026, 11, 1, 8);

  test('El mock entrega las reservas demo relativas a "hoy", en asc', () async {
    final repo = ReservaRepoMock(ahora: () => ahoraFija);

    final reservas = await repo.obtenerReservasPaciente(pacienteDemoId);

    expect(reservas, hasLength(2));
    // Próximo miércoles a las 10:30 (MS-74921, número 7) primero.
    expect(reservas[0].id, 'MS-74921');
    expect(reservas[0].fecha, DateTime(2026, 11, 4, 10, 30));
    expect(reservas[0].numero, 7);
    expect(reservas[0].especialidad, 'Terapia');
    expect(reservas[0].consultorio, 'Consultorio 3');
    expect(reservas[0].medico, 'Dr. Orlando Fernández');
    expect(reservas[0].estado, EstadoReservaPaciente.confirmada);
    // Una semana después a las 09:00 (MS-74922, número 1).
    expect(reservas[1].id, 'MS-74922');
    expect(reservas[1].fecha, DateTime(2026, 11, 11, 9, 0));
    expect(reservas[1].numero, 1);
  });

  test('Con el reloj pasado del miércoles salta a la semana siguiente', () async {
    // Miércoles 4/11 a las 11:00: la demo MS-74921 de ese día ya pasó.
    final repo = ReservaRepoMock(ahora: () => DateTime(2026, 11, 4, 11));

    final reservas = await repo.obtenerReservasPaciente(pacienteDemoId);

    expect(reservas, hasLength(2));
    expect(
      reservas.every((reserva) => reserva.fecha.isAfter(DateTime(2026, 11, 4, 11))),
      isTrue,
    );
    expect(reservas[0].fecha, DateTime(2026, 11, 11, 10, 30));
    expect(reservas[1].fecha, DateTime(2026, 11, 18, 9, 0));
  });

  test('Solo devuelve las reservas del paciente pedido', () async {
    final repo = ReservaRepoMock(ahora: () => ahoraFija);

    final reservas = await repo.obtenerReservasPaciente('otro-paciente');

    expect(reservas, isEmpty);
  });

  test('Filtra pasadas, ordena asc y solo confirma confirmadas', () async {
    final repo = ReservaRepoMock(
      ahora: () => DateTime(2026, 11, 6, 12),
      semillas: [
        // Desordenadas a propósito; incluye un estado distinto y pasadas.
        ReservaPaciente(
          id: 'MS-A0001',
          turnoId: 't',
          pacienteId: pacienteDemoId,
          medico: 'médico',
          especialidad: 'Esp.',
          consultorio: 'C1',
          fecha: DateTime(2026, 11, 20, 9),
          numero: 3,
        ),
        ReservaPaciente(
          id: 'MS-A0002',
          turnoId: 't',
          pacienteId: pacienteDemoId,
          medico: 'médico',
          especialidad: 'Esp.',
          consultorio: 'C1',
          fecha: DateTime(2026, 11, 6, 9), // pasada respecto al reloj
          numero: 2,
          estado: EstadoReservaPaciente.confirmada,
        ),
        ReservaPaciente(
          id: 'MS-A0003',
          turnoId: 't',
          pacienteId: pacienteDemoId,
          medico: 'médico',
          especialidad: 'Esp.',
          consultorio: 'C1',
          fecha: DateTime(2026, 11, 10, 15),
          numero: 4,
        ),
        ReservaPaciente(
          id: 'MS-B0004',
          turnoId: 't',
          pacienteId: 'otro',
          medico: 'médico',
          especialidad: 'Esp.',
          consultorio: 'C1',
          fecha: DateTime(2026, 12, 1, 9),
          numero: 1,
        ),
      ],
    );

    final reservas = await repo.obtenerReservasPaciente(pacienteDemoId);

    expect(reservas.map((reserva) => reserva.id), ['MS-A0003', 'MS-A0001']);
  });

  test('Con reservas demo del paciente vacías devuelve lista inmutable', () async {
    final repo = ReservaRepoMock(
      ahora: () => ahoraFija,
      semillas: const [],
    );

    final reservas = await repo.obtenerReservasPaciente(pacienteDemoId);

    expect(reservas, isEmpty);
    expect(() => reservas.clear(), throwsA(isA<UnsupportedError>()));
  });
}
