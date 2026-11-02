import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/datos_demo_paciente.dart';
import 'package:medisync/data/repositories/datos_demo_turnos.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/reserva_paciente.dart';
import 'package:medisync/domain/models/turno.dart' show DiaSemana;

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

  // ===========================================================================
  // Creación — `reservarHorario` (plan móvil 2, M1 · `reservarOrdenTurno`)
  // ===========================================================================

  group('reservarHorario', () {
    test('Alta feliz: id MS-XXXXXXXX, número del slot y queda en "Mis reservas"',
        () async {
      final repo = ReservaRepoMock(
        ahora: () => ahoraFija,
        generarCodigo: () => 'C0DE0A50',
      );

      final reserva = await repo.reservarHorario(
        pacienteId: pacienteDemoId,
        horario: HorarioDisponible(
          turnoId: 'turno-1',
          fecha: DateTime(2026, 11, 18),
          hora: '09:00',
          numero: 1,
        ),
      );

      expect(reserva.id, 'MS-C0DE0A50');
      expect(reserva.turnoId, 'turno-1');
      expect(reserva.pacienteId, pacienteDemoId);
      expect(reserva.medico, 'Dr. Orlando Fernández');
      expect(reserva.especialidad, 'Terapia');
      expect(reserva.consultorio, 'Consultorio 3');
      // La franja 1 del turno-1 (09:00 a 12:00, 12 números) son las 09:00.
      expect(reserva.fecha, DateTime(2026, 11, 18, 9, 0));
      expect(reserva.numero, 1);
      expect(reserva.estado, EstadoReservaPaciente.confirmada);

      // Persistencia en memoria: aparece en la lectura junto a las demo.
      final reservas = await repo.obtenerReservasPaciente(pacienteDemoId);
      expect(
        reservas.map((reserva) => reserva.id),
        ['MS-74921', 'MS-74922', 'MS-C0DE0A50'],
      );
    });

    test('Cada alta genera un id distinto (generador por defecto)', () async {
      final repo = ReservaRepoMock(ahora: () => ahoraFija);

      final primera = await repo.reservarHorario(
        pacienteId: pacienteDemoId,
        horario: HorarioDisponible(
          turnoId: 'turno-8',
          fecha: DateTime(2026, 11, 4),
          hora: '08:00',
          numero: 1,
        ),
      );
      final segunda = await repo.reservarHorario(
        pacienteId: pacienteDemoId,
        horario: HorarioDisponible(
          turnoId: 'turno-8',
          fecha: DateTime(2026, 11, 11),
          hora: '08:00',
          numero: 1,
        ),
      );

      expect(primera.id, isNot(equals(segunda.id)));
      for (final reserva in [primera, segunda]) {
        expect(reserva.id, matches(RegExp(r'^MS-[0-9A-F]{8}$')));
      }
    });

    test('409 · slot ya tomado (otro paciente lo reservó en el estado)',
        () async {
      final repo = ReservaRepoMock(ahora: () => ahoraFija);

      await repo.reservarHorario(
        pacienteId: pacienteDemoId,
        horario: HorarioDisponible(
          turnoId: 'turno-8',
          fecha: DateTime(2026, 11, 4),
          hora: '08:00',
          numero: 1,
        ),
      );

      await expectLater(
        repo.reservarHorario(
          pacienteId: 'pac-02',
          horario: HorarioDisponible(
            turnoId: 'turno-8',
            fecha: DateTime(2026, 11, 4),
            hora: '08:00',
            numero: 1,
          ),
        ),
        throwsA(
          isA<ErrorConflicto>()
              .having((error) => error.status, 'status', 409)
              .having(
                (error) => error.mensajeDeBackend,
                'mensaje',
                'La hora seleccionada ya no está disponible para esa fecha.',
              ),
        ),
      );
    });

    test('409 · duplicado del paciente para el mismo turno+fecha', () async {
      final repo = ReservaRepoMock(ahora: () => ahoraFija);

      await expectLater(
        // El seed demo MS-74921 ya ocupa el turno-1 del 4/11 para pac-01.
        repo.reservarHorario(
          pacienteId: pacienteDemoId,
          horario: HorarioDisponible(
            turnoId: 'turno-1',
            fecha: DateTime(2026, 11, 4),
            hora: '09:00',
            numero: 1,
          ),
        ),
        throwsA(
          isA<ErrorConflicto>()
              .having((error) => error.status, 'status', 409)
              .having(
                (error) => error.mensajeDeBackend,
                'mensaje',
                'Ya tiene una reserva para ese turno en esa fecha.',
              ),
        ),
      );
    });

    test('409 · especialidad con pase requerido sin pase vigente (pases.js)',
        () async {
      final repo = ReservaRepoMock(ahora: () => ahoraFija);

      await expectLater(
        // Psiquiatría (turno-6, viernes) exige pase y pac-01 no lo tiene.
        repo.reservarHorario(
          pacienteId: pacienteDemoId,
          horario: HorarioDisponible(
            turnoId: 'turno-6',
            fecha: DateTime(2026, 11, 6),
            hora: '09:00',
            numero: 1,
          ),
        ),
        throwsA(
          isA<ErrorConflicto>()
              .having((error) => error.status, 'status', 409)
              .having(
                (error) => error.mensajeDeBackend,
                'mensaje',
                'La especialidad Psiquiatría requiere un pase médico previo '
                'otorgado por un profesional. No posees un pase vigente '
                'para esta especialidad.',
              ),
        ),
      );
    });

    test('Con pase vigente para la especialidad la reserva se confirma',
        () async {
      // Turno de Cardiología (requierePase) inyectado para probar la rama
      // positiva de `tienePaseVigente`: pac-01 trae el pase demo PAS-91823
      // de Cardiología vigente (pases.js · PASES_INICIALES).
      final repo = ReservaRepoMock(
        ahora: () => ahoraFija,
        turnos: const [
          TurnoDemo(
            id: 'turno-cardio',
            diaSemana: DiaSemana.LUNES,
            horaInicio: '09:00',
            horaFin: '12:00',
            medico: 'médico',
            especialidad: 'Cardiología',
            consultorio: 'Consultorio 2',
            maxNumeros: 6,
          ),
        ],
      );

      final reserva = await repo.reservarHorario(
        pacienteId: pacienteDemoId,
        horario: HorarioDisponible(
          turnoId: 'turno-cardio',
          fecha: DateTime(2026, 11, 2),
          hora: '09:00',
          numero: 1,
        ),
      );

      expect(reserva.especialidad, 'Cardiología');
      expect(reserva.fecha, DateTime(2026, 11, 2, 9, 0));
    });

    test('404 · turno inexistente o fecha ajena al turno/suspendida', () async {
      final repo = ReservaRepoMock(
        ahora: () => ahoraFija,
        turnos: const [
          TurnoDemo(
            id: 'turno-dom',
            diaSemana: DiaSemana.DOMINGO,
            horaInicio: '09:00',
            horaFin: '12:00',
            medico: 'médico',
            especialidad: 'Terapia',
            consultorio: 'Consultorio 1',
            maxNumeros: 4,
          ),
        ],
      );

      // Turno inexistente.
      await expectLater(
        repo.reservarHorario(
          pacienteId: pacienteDemoId,
          horario: HorarioDisponible(
            turnoId: 'turno-inexistente',
            fecha: DateTime(2026, 11, 1),
            hora: '09:00',
            numero: 1,
          ),
        ),
        throwsA(
          isA<ErrorNoEncontrado>()
              .having((error) => error.status, 'status', 404)
              .having(
                (error) => error.mensajeDeBackend,
                'mensaje',
                'El turno no está disponible para la fecha indicada.',
              ),
        ),
      );

      // Fecha ajena al día del turno.
      await expectLater(
        repo.reservarHorario(
          pacienteId: pacienteDemoId,
          horario: HorarioDisponible(
            turnoId: 'turno-dom',
            fecha: DateTime(2026, 11, 2), // lunes
            hora: '09:00',
            numero: 1,
          ),
        ),
        throwsA(isA<ErrorNoEncontrado>()),
      );
    });

    test('404 · horario fuera de la grilla, pasado o suspendido', () async {
      final repo = ReservaRepoMock(
        ahora: () => ahoraFija,
        // `final` (no `const`): `SuspensionTurnoDemo` lleva `DateTime`.
        turnos: [
          const TurnoDemo(
            id: 'turno-dom',
            diaSemana: DiaSemana.DOMINGO,
            horaInicio: '09:00',
            horaFin: '12:00',
            medico: 'médico',
            especialidad: 'Terapia',
            consultorio: 'Consultorio 1',
            maxNumeros: 4,
          ),
          TurnoDemo(
            id: 'turno-dom-suspendido',
            diaSemana: DiaSemana.DOMINGO,
            horaInicio: '09:00',
            horaFin: '12:00',
            medico: 'médico',
            especialidad: 'Terapia',
            consultorio: 'Consultorio 1',
            maxNumeros: 4,
            suspension: SuspensionTurnoDemo(
              desde: DateTime(2026, 11, 8),
              hasta: DateTime(2026, 11, 15),
            ),
          ),
        ],
      );

      Future<Object?> intentar(
        String hora, {
        DateTime? fecha,
        String? turnoId,
        int numero = 1,
      }) =>
          repo.reservarHorario(
            pacienteId: pacienteDemoId,
            horario: HorarioDisponible(
              turnoId: turnoId ?? 'turno-dom',
              fecha: fecha ?? DateTime(2026, 11, 1),
              hora: hora,
              numero: numero,
            ),
          );

      final mensaje =
          'El horario ya no está disponible. Selecciona otro horario.';
      // Hora ajena a la grilla del número pedido (09:00 → 10:30).
      await expectLater(
        intentar('10:30'),
        throwsA(
          isA<ErrorNoEncontrado>()
              .having((error) => error.status, 'status', 404)
              .having((error) => error.mensajeDeBackend, 'mensaje', mensaje),
        ),
      );
      // Fecha suspendida → el 404 general del contrato («turno no
      // disponible para la fecha»), como el backend (TurnoInexistente).
      await expectLater(
        intentar('09:00', turnoId: 'turno-dom-suspendido', fecha: DateTime(2026, 11, 8)),
        throwsA(
          isA<ErrorNoEncontrado>()
              .having((error) => error.status, 'status', 404)
              .having(
                (error) => error.mensajeDeBackend,
                'mensaje',
                'El turno no está disponible para la fecha indicada.',
              ),
        ),
      );
    });

    test('404 · franja ya pasada del día en curso', () async {
      // Domingo 1/11 a las 09:30: la franja de las 09:00 ya pasó.
      final repo = ReservaRepoMock(
        ahora: () => DateTime(2026, 11, 1, 9, 30),
        turnos: const [
          TurnoDemo(
            id: 'turno-dom',
            diaSemana: DiaSemana.DOMINGO,
            horaInicio: '09:00',
            horaFin: '12:00',
            medico: 'médico',
            especialidad: 'Terapia',
            consultorio: 'Consultorio 1',
            maxNumeros: 4,
          ),
        ],
      );

      await expectLater(
        repo.reservarHorario(
          pacienteId: pacienteDemoId,
          horario: HorarioDisponible(
            turnoId: 'turno-dom',
            fecha: DateTime(2026, 11, 1),
            hora: '09:00',
            numero: 1,
          ),
        ),
        throwsA(
          isA<ErrorNoEncontrado>()
              .having((error) => error.status, 'status', 404)
              .having(
                (error) => error.mensajeDeBackend,
                'mensaje',
                'El horario ya no está disponible. Selecciona otro horario.',
              ),
        ),
      );
    });
  });
}
