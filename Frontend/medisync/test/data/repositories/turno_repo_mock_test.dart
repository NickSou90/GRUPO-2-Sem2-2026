import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/turno_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/preview_suspension.dart';
import 'package:medisync/domain/models/turno.dart';

/// Reloj fijo del demo: martes 20/10/2026 09:00 (America/Montevideo tratada
/// como hora local). La semilla de reservas se genera relativa a este
/// instante, así la RN-11 queda determinista:
/// · reserva 1 → próximo MIERCOLES 10:30 = 21/10/2026 10:30 (número 7)
/// · reserva 2 → misma fecha +7 días a las 09:00 = 28/10/2026 09:00 (número 1)
final martes20deOctubre9am = DateTime(2026, 10, 20, 9);

TurnoRepoMock nuevoRepo() => TurnoRepoMock(ahora: () => martes20deOctubre9am);

Future<ApiError> falloEsperado(
  Future<Object?> Function() accion,
  Type tipo,
) async {
  try {
    await accion();
    fail('Esperaba $tipo y la llamada terminó sin error.');
  } on ApiError catch (error) {
    expect(error.runtimeType, tipo);
    return error;
  }
}

/// Preview + confirmación correcta en un paso (flujo 4–7 del CU 4.2).
Future<void> suspender(
  TurnoRepoMock repo, {
  required int turnoId,
  required TipoSuspension tipo,
}) async {
  final preview = await repo.previsualizarSuspension(
    turnoId: turnoId,
    tipo: tipo,
  );
  await repo.confirmarSuspension(
    turnoId: turnoId,
    tipo: tipo,
    fechaEnVigorConfirmada: preview.fechaEntradaEnVigor,
    huellaReservasConfirmadas: preview.huellaReservasConfirmadas!,
  );
}

void main() {
  group('TurnoRepoMock · semilla y catálogos', () {
    test('semilla con 8 turnos HABILITADO y sin suspensión', () async {
      final turnos = await nuevoRepo().listarTurnos();

      expect(turnos, hasLength(8));
      expect(turnos.map((turno) => turno.id), [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(
        turnos.every((turno) => turno.estado == EstadoTurno.HABILITADO),
        isTrue,
      );

      final turno1 = turnos.singleWhere((turno) => turno.id == 1);
      expect(turno1.diaSemana, DiaSemana.MIERCOLES);
      expect(turno1.horaInicio, '09:00:00');
      expect(turno1.horaFin, '12:00:00');
      expect(turno1.medicoId, 1);
      expect(turno1.especialidadId, 1);
      expect(turno1.consultorioId, 3);
      expect(turno1.capacidadMaxima, 12);

      final turno8 = turnos.singleWhere((turno) => turno.id == 8);
      expect(turno8.diaSemana, DiaSemana.MIERCOLES);
      expect(turno8.horaInicio, '08:00:00');
      expect(turno8.horaFin, '12:00:00');
      expect(turno8.medicoId, 8);
      expect(turno8.especialidadId, 6);
      expect(turno8.consultorioId, 5);
      expect(turno8.capacidadMaxima, 16);
    });

    test('obtenerDatosFormularioAlta coherente con la semilla', () async {
      final repo = nuevoRepo();
      final datos = await repo.obtenerDatosFormularioAlta();
      final turnos = await repo.listarTurnos();

      expect(datos.especialidades.map((e) => e.id), [1, 2, 3, 4, 5, 6]);
      expect(datos.especialidades.map((e) => e.texto), [
        'Terapia',
        'Pediatría',
        'Oftalmología',
        'Psiquiatría',
        'Psicología',
        'Urología',
      ]);
      expect(datos.consultorios.map((c) => c.texto), [
        'Consultorio 1',
        'Consultorio 2',
        'Consultorio 3',
        'Consultorio 4',
        'Consultorio 5',
        'Consultorio 6',
      ]);
      expect(datos.medicos, hasLength(8));
      expect(datos.medicos.map((m) => m.especialidadId), [
        1,
        1,
        2,
        2,
        3,
        4,
        5,
        6,
      ]);
      final medico5 = datos.medicos.singleWhere((m) => m.id == 5);
      expect(medico5.texto, 'Dra. Laura Méndez');
      expect(medico5.especialidadId, 3);

      // Coherencia cruzada: cada turno resuelve sus IDs en los catálogos.
      for (final turno in turnos) {
        expect(
          datos.medicos.any((m) => m.id == turno.medicoId),
          isTrue,
          reason: 'medicoId ${turno.medicoId} del turno ${turno.id}',
        );
        expect(
          datos.especialidades.any((e) => e.id == turno.especialidadId),
          isTrue,
          reason:
              'especialidadId ${turno.especialidadId} del turno '
              '${turno.id}',
        );
        expect(
          datos.consultorios.any((c) => c.id == turno.consultorioId),
          isTrue,
          reason:
              'consultorioId ${turno.consultorioId} del turno '
              '${turno.id}',
        );
      }
    });

    test(
      'semilla con 2 reservas confirmadas del turno 1 (paciente demo)',
      () async {
        final preview = await nuevoRepo().previsualizarSuspension(
          turnoId: 1,
          tipo: TipoSuspension.TEMPORAL,
        );

        final reservas = preview.reservasAfectadas;
        expect(reservas, hasLength(2));
        // Orden ASC por fecha: 21/10 10:30 (número 7) y 28/10 09:00 (número 1).
        expect(reservas.map((r) => r.numeroEnTurno), [7, 1]);
        for (final reserva in reservas) {
          expect(reserva.nombrePaciente, 'Romina Oliveira');
          expect(reserva.cedulaPaciente, '4.821.934-2');
          expect(reserva.pacienteId, 1);
          expect(reserva.estado, EstadoReserva.RESERVADO);
        }
      },
    );
  });

  group('TurnoRepoMock · RN-11 (fecha de entrada en vigor)', () {
    test('turno con reservas futuras → día siguiente a la última', () async {
      final preview = await nuevoRepo().previsualizarSuspension(
        turnoId: 1,
        tipo: TipoSuspension.TEMPORAL,
      );

      // Última reserva: 28/10/2026 09:00 → entra en vigor el 29/10/2026.
      expect(preview.turno.id, 1);
      expect(preview.tipo, TipoSuspension.TEMPORAL);
      expect(preview.fechaEntradaEnVigor, '2026-10-29');
      // Huella sintética del demo: determinista (recetas del plan).
      expect(preview.huellaReservasConfirmadas, 'huella-demo-2-2026-10-29');
    });

    test(
      'turno sin reservas → HOY (aplicación inmediata, paso 4.1A)',
      () async {
        final preview = await nuevoRepo().previsualizarSuspension(
          turnoId: 2,
          tipo: TipoSuspension.PERMANENTE,
        );

        expect(preview.reservasAfectadas, isEmpty);
        expect(preview.fechaEntradaEnVigor, '2026-10-20');
        // Sin reservas: huella del demo con cero reservas (huella vacía del
        // SHA-256 del backend sobre la lista vacía).
        expect(preview.huellaReservasConfirmadas, 'huella-demo-0-2026-10-20');
      },
    );

    test('el preview NO cambia el estado del turno', () async {
      final repo = nuevoRepo();
      await repo.previsualizarSuspension(
        turnoId: 1,
        tipo: TipoSuspension.TEMPORAL,
      );

      final disponibles = await repo.listarTurnos(
        estado: EstadoTurno.HABILITADO,
      );

      expect(disponibles, hasLength(8));
    });

    test(
      'turno inexistente → ErrorNoEncontrado con el mensaje del mock',
      () async {
        final error = await falloEsperado(
          () => nuevoRepo().previsualizarSuspension(
            turnoId: 99,
            tipo: TipoSuspension.TEMPORAL,
          ),
          ErrorNoEncontrado,
        );

        expect(error.mensajeDeBackend, 'No se encontró el turno.');
      },
    );
  });

  group('TurnoRepoMock · listarTurnos · filtros y paginación', () {
    test('filtra por especialidad', () async {
      final repo = nuevoRepo();

      final terapia = await repo.listarTurnos(especialidadId: 1);
      final pediatria = await repo.listarTurnos(especialidadId: 2);

      expect(terapia.map((turno) => turno.id), [1, 4]);
      expect(pediatria.map((turno) => turno.id), [3, 5]);
    });

    test('filtra por consultorio', () async {
      final turnos = await nuevoRepo().listarTurnos(consultorioId: 5);

      expect(turnos.map((turno) => turno.id), [2, 8]);
    });

    test('filtra por estado', () async {
      final repo = nuevoRepo();
      await suspender(repo, turnoId: 1, tipo: TipoSuspension.TEMPORAL);

      final disponibles = await repo.listarTurnos(
        estado: EstadoTurno.HABILITADO,
      );
      final suspendidos = await repo.listarTurnos(
        estado: EstadoTurno.SUSPENDIDO_TEMPORAL,
      );

      expect(disponibles, hasLength(7));
      expect(suspendidos.map((turno) => turno.id), [1]);
    });

    test('combina filtros por igualdad', () async {
      final turnos = await nuevoRepo().listarTurnos(
        especialidadId: 1,
        consultorioId: 2,
      );

      expect(turnos.map((turno) => turno.id), [4]);
    });

    test('pagina con page/size (sublist desde page * size)', () async {
      final repo = nuevoRepo();

      final pagina0 = await repo.listarTurnos(page: 0, size: 3);
      final pagina1 = await repo.listarTurnos(page: 1, size: 3);
      final pagina2 = await repo.listarTurnos(page: 2, size: 3);
      final pagina3 = await repo.listarTurnos(page: 3, size: 3);

      expect(pagina0.map((turno) => turno.id), [1, 2, 3]);
      expect(pagina1.map((turno) => turno.id), [4, 5, 6]);
      expect(pagina2.map((turno) => turno.id), [7, 8]);
      expect(pagina3, isEmpty);
    });

    test('pagina sobre el resultado ya filtrado', () async {
      final repo = nuevoRepo();

      final pagina1 = await repo.listarTurnos(
        especialidadId: 2,
        page: 1,
        size: 1,
      );

      expect(pagina1.map((turno) => turno.id), [5]);
    });
  });

  group('TurnoRepoMock · control optimista de la confirmación', () {
    test('confirmar sin preview previo → ErrorDatosInvalidos exacto', () async {
      final error = await falloEsperado(
        () => nuevoRepo().confirmarSuspension(
          turnoId: 1,
          tipo: TipoSuspension.TEMPORAL,
          fechaEnVigorConfirmada: '2026-10-29',
          huellaReservasConfirmadas: 'huella-demo-2-2026-10-29',
        ),
        ErrorDatosInvalidos,
      );

      expect(
        error.mensajeDeBackend,
        'Las reservas cambiaron. Revise nuevamente la fecha de vigencia antes '
        'de confirmar.',
      );
    });

    test('preview de OTRO turno no habilita la confirmación', () async {
      final repo = nuevoRepo();
      await repo.previsualizarSuspension(
        turnoId: 2,
        tipo: TipoSuspension.TEMPORAL,
      );

      final error = await falloEsperado(
        () => repo.confirmarSuspension(
          turnoId: 1,
          tipo: TipoSuspension.TEMPORAL,
          fechaEnVigorConfirmada: '2026-10-29',
          huellaReservasConfirmadas: 'huella-demo-0-2026-10-20',
        ),
        ErrorDatosInvalidos,
      );

      expect(
        error.mensajeDeBackend,
        'Las reservas cambiaron. Revise nuevamente la fecha de vigencia antes '
        'de confirmar.',
      );
    });

    test('fecha distinta al preview → error exacto; repetir el preview y '
        'confirmar con la fecha correcta → SUSPENDIDO_TEMPORAL', () async {
      final repo = nuevoRepo();
      final preview = await repo.previsualizarSuspension(
        turnoId: 1,
        tipo: TipoSuspension.TEMPORAL,
      );
      expect(preview.fechaEntradaEnVigor, '2026-10-29');

      // La fecha confirmada difiere de la calculada AHORA → control
      // optimista del mock (el backend real la rechaza con 400).
      final error = await falloEsperado(
        () => repo.confirmarSuspension(
          turnoId: 1,
          tipo: TipoSuspension.TEMPORAL,
          fechaEnVigorConfirmada: '2026-10-20',
          huellaReservasConfirmadas: 'huella-demo-2-2026-10-29',
        ),
        ErrorDatosInvalidos,
      );
      expect(
        error.mensajeDeBackend,
        'Las reservas cambiaron. Revise nuevamente la fecha de vigencia antes '
        'de confirmar.',
      );

      // Se repite el preview (pasos 4–5) y se confirma con ESA fecha.
      final previewRepetido = await repo.previsualizarSuspension(
        turnoId: 1,
        tipo: TipoSuspension.TEMPORAL,
      );
      final turno = await repo.confirmarSuspension(
        turnoId: 1,
        tipo: TipoSuspension.TEMPORAL,
        fechaEnVigorConfirmada: previewRepetido.fechaEntradaEnVigor,
        huellaReservasConfirmadas: previewRepetido.huellaReservasConfirmadas!,
      );

      expect(turno.id, 1);
      expect(turno.estado, EstadoTurno.SUSPENDIDO_TEMPORAL);
      final suspendidos = await repo.listarTurnos(
        estado: EstadoTurno.SUSPENDIDO_TEMPORAL,
      );
      expect(suspendidos.map((t) => t.id), [1]);
    });

    test('tipo PERMANENTE → SUSPENDIDO_PERMANENTE', () async {
      final repo = nuevoRepo();
      await suspender(repo, turnoId: 1, tipo: TipoSuspension.PERMANENTE);

      final suspendidos = await repo.listarTurnos(
        estado: EstadoTurno.SUSPENDIDO_PERMANENTE,
      );

      expect(suspendidos.map((t) => t.id), [1]);
    });

    test(
      'ya suspendido → ErrorDatosInvalidos con el mensaje del mock',
      () async {
        final repo = nuevoRepo();
        await suspender(repo, turnoId: 1, tipo: TipoSuspension.TEMPORAL);

        final error = await falloEsperado(
          () => repo.previsualizarSuspension(
            turnoId: 1,
            tipo: TipoSuspension.TEMPORAL,
          ),
          ErrorDatosInvalidos,
        );

        expect(
          error.mensajeDeBackend,
          'Este turno ya tiene una suspensión vigente o programada.',
        );
      },
    );
  });

  group('TurnoRepoMock · habilitación', () {
    test(
      'habilitar un suspendido → HABILITADO con el día/franja recibidos',
      () async {
        final repo = nuevoRepo();
        await suspender(repo, turnoId: 1, tipo: TipoSuspension.TEMPORAL);

        final habilitado = await repo.habilitarTurno(
          turnoId: 1,
          diaSemana: DiaSemana.LUNES,
          horaInicio: '10:00:00',
          horaFin: '13:00:00',
        );

        expect(habilitado.id, 1);
        expect(habilitado.estado, EstadoTurno.HABILITADO);
        expect(habilitado.diaSemana, DiaSemana.LUNES);
        expect(habilitado.horaInicio, '10:00:00');
        expect(habilitado.horaFin, '13:00:00');
        // Conserva el resto del turno.
        expect(habilitado.medicoId, 1);
        expect(habilitado.especialidadId, 1);
        expect(habilitado.consultorioId, 3);
        expect(habilitado.capacidadMaxima, 12);

        // El listado refleja el cambio.
        final disponibles = await repo.listarTurnos(
          estado: EstadoTurno.HABILITADO,
        );
        final turno1 = disponibles.singleWhere((turno) => turno.id == 1);
        expect(turno1.diaSemana, DiaSemana.LUNES);
        expect(turno1.horaInicio, '10:00:00');
      },
    );

    test('tras habilitar, el turno admite una nueva suspensión', () async {
      final repo = nuevoRepo();
      await suspender(repo, turnoId: 1, tipo: TipoSuspension.PERMANENTE);
      await repo.habilitarTurno(
        turnoId: 1,
        diaSemana: DiaSemana.MIERCOLES,
        horaInicio: '09:00:00',
        horaFin: '12:00:00',
      );

      final preview = await repo.previsualizarSuspension(
        turnoId: 1,
        tipo: TipoSuspension.TEMPORAL,
      );

      expect(preview.turno.estado, EstadoTurno.HABILITADO);
      expect(preview.fechaEntradaEnVigor, '2026-10-29');
    });

    test(
      'habilitar un turno no suspendido → ErrorDatosInvalidos exacto',
      () async {
        final error = await falloEsperado(
          () => nuevoRepo().habilitarTurno(
            turnoId: 2,
            diaSemana: DiaSemana.JUEVES,
            horaInicio: '14:00:00',
            horaFin: '18:00:00',
          ),
          ErrorDatosInvalidos,
        );

        expect(error.mensajeDeBackend, 'El turno no está suspendido.');
      },
    );

    test('habilitar un turno inexistente → ErrorNoEncontrado', () async {
      final error = await falloEsperado(
        () => nuevoRepo().habilitarTurno(
          turnoId: 99,
          diaSemana: DiaSemana.LUNES,
          horaInicio: '09:00:00',
          horaFin: '12:00:00',
        ),
        ErrorNoEncontrado,
      );

      expect(error.mensajeDeBackend, 'No se encontró el turno.');
    });
  });

  group('TurnoRepoMock · alta en memoria (parte de la interface)', () {
    test('crearTurno agrega un turno HABILITADO con id secuencial', () async {
      final repo = nuevoRepo();

      final creado = await repo.crearTurno(
        diaSemana: DiaSemana.LUNES,
        horaInicio: '09:00:00',
        horaFin: '12:00:00',
        medicoId: 3,
        especialidadId: 2,
        consultorioId: 6,
        capacidadMaxima: 10,
      );

      expect(creado.id, 9);
      expect(creado.estado, EstadoTurno.HABILITADO);
      expect(creado.diaSemana, DiaSemana.LUNES);

      final turnos = await repo.listarTurnos();
      expect(turnos, hasLength(9));
      expect(turnos.last.id, 9);
    });

    test('crearTurno rechaza datos inválidos (mensaje del mock)', () async {
      final error = await falloEsperado(
        () => nuevoRepo().crearTurno(
          diaSemana: DiaSemana.LUNES,
          horaInicio: '12:00:00',
          horaFin: '12:00:00',
          medicoId: 3,
          especialidadId: 2,
          consultorioId: 6,
          capacidadMaxima: 10,
        ),
        ErrorDatosInvalidos,
      );

      expect(
        error.mensajeDeBackend,
        'Complete los campos, indique un horario de fin posterior al inicio y '
        'entre 1 y 100 números.',
      );
    });
  });
}
