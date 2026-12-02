import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/datos_demo_reserva.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/data/services/api_error.dart';

/// Tests del `ReservaRepoMock` (fase visual — sin red, reloj fijo).
///
/// Interfaz UNIFICADA (plan Móvil 4 §2.1): firmas congeladas D-5 de la web +
/// la lectura `obtenerReservasPaciente`. El seed default lleva además la
/// re-siembra del móvil: pases demo (Cardiología/Oftalmología) y reservas
/// pasadas (MS-74170/73152/72980 → ids 74170/73152/72980); el código
/// MS-74921 queda como id numérico 74921 con formato de presentación
/// `MS-<id>`.
///
/// Reloj fijo: lunes 26/10/2026 08:00 local. Fechas derivadas:
///  · Reserva demo MS-74921 (turno-1, Terapia/Miércoles): 28/10 10:30 n.º 7.
///  · Reserva demo MS-74922: 04/11 09:00 n.º 1.
///  · Reserva demo cupo (turno-2, Oftalmología, otro paciente): 29/10 15:30
///    n.º 2 (ve la franja 14:00 «libre» y el POST reprueba por cupo).
///  · Reservas pasadas demo del paciente: MS-74170 19/10 10:30 n.º 6 (hace
///    7 días), MS-73152 26/09 09:00 n.º 2 (hace 30) y MS-72980 27/08 16:30
///    n.º 3 (hace 60).
const fija = 'lunes 26 de octubre de 2026 08:00';
final ahoraFija = DateTime(2026, 10, 26, 8, 0);

/// Los cuatro errores demo del contrato BEYAN con estado y mensaje EXACTOS.
Future<ApiError> errorEsperado(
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

DatosDemoReserva seedNormal() => DatosDemoReserva.demo(ahora: () => ahoraFija);

ReservaRepoMock repo({DatosDemoReserva? datos, DateTime Function()? ahora}) =>
    ReservaRepoMock(ahora: ahora ?? () => ahoraFija, datos: datos);

void main() {
  group('ReservaRepoMock · catálogo y turnos', () {
    test('catálogo: 7 especialidades (Cardiología sin turnos) + 6 consultorios',
        () async {
      final catalogo = await repo().cargarCatalogo();

      expect(catalogo.especialidades, hasLength(7));
      expect(catalogo.especialidades.map((e) => e.nombre).toList(), [
        'Terapia',
        'Oftalmología',
        'Pediatría',
        'Psiquiatría',
        'Psicología',
        'Urología',
        'Cardiología',
      ]);
      expect(
        catalogo.especialidades.firstWhere((e) => e.nombre == 'Psiquiatría').requierePase,
        isTrue,
      );
      expect(
        catalogo.especialidades.firstWhere((e) => e.nombre == 'Cardiología').requierePase,
        isTrue,
      );
      expect(catalogo.consultorios.map((c) => c.nombre).take(3).toList(),
          ['Consultorio 1', 'Consultorio 2', 'Consultorio 3']);
    });

    test('turnos habilitados: los 8 del seed con nombres resueltos', () async {
      final turnos = await repo().listarTurnosHabilitados();

      expect(turnos, hasLength(8));
      expect(turnos.every((t) => t.estado == EstadoTurno.HABILITADO), isTrue);
      expect(turnos.every((t) => t.nombreMedico != null), isTrue);
      expect(turnos.every((t) => t.nombreEspecialidad != null), isTrue);
      // Ajuste demo 2: Oftalmología (turno-2) con capacidad 1.
      expect(
        turnos
            .firstWhere((t) => t.nombreEspecialidad == 'Oftalmología')
            .capacidadMaxima,
        1,
      );
    });

    test('datos del paciente del ticket vienen del seed (sin hardcodear en vistas)',
        () async {
      final datos = await repo().datosDelPaciente();

      expect(datos, isNotNull);
      expect(datos!.nombre, 'Romina Oliveira');
      expect(datos.cedula, '4.821.934-2');
      expect(datos.correo, 'paciente@medisync.com');
    });
  });

  group('ReservaRepoMock · horarios de turno (turnos.js port)', () {
    test('agendasDeTurnos (lote, CU 2.2) = horariosDeTurno de cada turno, '
        'agrupado por turno.id', () async {
      final mock = repo();
      final turnos = [_turnoDe(1), _turnoDe(8)];

      final agendas = await mock.agendasDeTurnos(turnos);

      expect(agendas.keys, [1, 8]);
      for (final turno in turnos) {
        final esperado = await mock.horariosDeTurno(turno);
        expect(
          agendas[turno.id]!.map((d) => (d.fecha, d.total)),
          esperado.map((d) => (d.fecha, d.total)),
        );
      }
    });

    test(
        'turno-1 (Miércoles 09:00–12:00, capacidad 12): 4 fechas dentro de las 4 semanas',
        () async {
      final dias = await repo().horariosDeTurno(_turnoDe(1));

      expect(dias.map((d) => d.fecha), [
        DateTime(2026, 10, 28),
        DateTime(2026, 11, 4),
        DateTime(2026, 11, 11),
        DateTime(2026, 11, 18),
      ]);
      // $fija + reservas demo (28/10 n.º7 y 04/11 n.º1 ocupadas).
      expect(dias.map((d) => d.total), [11, 11, 12, 12]);
    });

    test('franja dividida en capacidad franjas (excluye horaFin)', () async {
      // Turno-8: Miércoles 08:00–12:00 con capacidad 16 → franjas de 15
      // minutos; la última franja es 11:45 (12:00 = horaFin EXCLUDED).
      final dias = await repo().horariosDeTurno(_turnoDe(8));

      final sinReservas = dias.lastWhere((d) => !d.fecha.isBefore(DateTime(2026, 11, 11)));
      final horas = (sinReservas.grupos.single.horarios).map((h) => h.hora).toList();

      expect(horas.first, '08:00');
      expect(horas.last, '11:45');
      expect(horas, hasLength(16));
      expect((sinReservas.grupos.single.horarios).last.numero, 16);
    });

    test('horas ocupadas por las reservas demo no se ofrecen', () async {
      final dias = await repo().horariosDeTurno(_turnoDe(1));

      final veintiocho = dias.first; // 28/10 — MS-74921 ocupa 10:30 (n.º 7)
      final elDeNoviembre = dias[1]; // 04/11 — MS-74922 ocupa 09:00 (n.º 1)

      expect(
        veintiocho.grupos.single.horarios.any((h) => h.hora == '10:30'),
        isFalse,
      );
      expect(
        veintiocho.grupos.single.horarios.any((h) => h.hora == '09:00'),
        isTrue,
      );
      expect(
        elDeNoviembre.grupos.single.horarios.any((h) => h.hora == '09:00'),
        isFalse,
      );
    });

    test('RN-06: franjas de hoy a menos de 15 minutos quedan excluidas',
        () async {
      // Miércoles 28/10 09:45 → RN-06 excluye franjas 09:00–09:45 (menos de
      // 15 min) y la ocupada 10:30 → quedan 10:00–11:45 sin esa hora: 7.
      final repoM = ReservaRepoMock(
        ahora: () => DateTime(2026, 10, 28, 9, 45),
        datos: seedNormal(),
      );

      final dias = await repoM.horariosDeTurno(_turnoDe(1));

      expect(dias.first.fecha, DateTime(2026, 10, 28));
      expect(dias.first.total, 7);
      expect(
        dias.first.grupos.single.horarios.first.hora,
        '10:00',
      );
    });

    test('sin franjas del día de hoy (todas vencidas): la fecha no se lista',
        () async {
      final repoM = ReservaRepoMock(
        ahora: () => DateTime(2026, 10, 28, 15, 0),
        datos: seedNormal(),
      );

      final dias = await repoM.horariosDeTurno(_turnoDe(1));

      expect(dias.first.fecha, DateTime(2026, 11, 4));
    });

    test('suspensión demo excluye la fecha (variante de test del seed)',
        () async {
      final base = seedNormal();
      final conSuspension = DatosDemoReserva(
        especialidades: base.especialidades,
        consultorios: base.consultorios,
        turnos: base.turnos,
        reservasDemo: base.reservasDemo,
        pases: base.pases,
        suspensiones: {1: DateTime(2026, 11, 4)},
        paciente: base.paciente,
        idPaciente: base.idPaciente,
        idPrimeraReservaNueva: base.idPrimeraReservaNueva,
      );

      final dias = await repo(datos: conSuspension).horariosDeTurno(_turnoDe(1));

      // Regla del plan §6.2: TODA fecha igual o posterior a `desde` (04/11)
      // se descarta — quedan solo las anteriores.
      expect(dias.map((d) => d.fecha), [DateTime(2026, 10, 28)]);
    });

    test('grupos por consultorio: un grupo del turno con su consultorio',
        () async {
      final dias = await repo().horariosDeTurno(_turnoDe(1));

      expect(dias.first.grupos, hasLength(1));
      expect(dias.first.grupos.single.consultorio, 'Consultorio 3');
      expect(dias.first.grupos.single.consultorioId, 3);
      expect(dias.first.grupos.single.horarios.isSortedByHora, isTrue);
    });

    test(
        'cupo demo (Oftalmología, capacidad 1): la franja 14:00 se ve «libre»',
        () async {
      final dias = await repo().horariosDeTurno(_turnoDe(2));

      // 27/10 ya «cuenta» con la reserva demo de otro paciente y, aunque su
      // n.º/hora no coinciden con la única franja (se ve libre), el POST
      // demo reprueba por cupo (ver test de abajo).
      expect(dias.map((d) => d.fecha), [
        DateTime(2026, 10, 29),
        DateTime(2026, 11, 5),
        DateTime(2026, 11, 12),
        DateTime(2026, 11, 19),
      ]);
      expect(
        dias.every((d) => d.grupos.single.horarios.any((h) => h.hora == '14:00')),
        isTrue,
      );
    });
  });

  group('ReservaRepoMock · confirmarReserva (pasos del CU en demo)', () {
    test('404 con mensaje EXACTO: turno inexistente', () async {
      final error = await errorEsperado(
        () => repo().confirmarReserva(
          turnoId: 99,
          fecha: DateTime(2026, 10, 28),
          hora: '09:00',
        ),
        ErrorNoEncontrado,
      );

      expect(error.mensajeDeBackend,
          'El turno no está disponible para la fecha indicada.');
      expect(error.status, 404);
    });

    test('404 con mensaje EXACTO: fecha no aplicable al día del turno',
        () async {
      // 03/11/2026 es martes — turno-1 es Miércoles.
      final error = await errorEsperado(
        () => repo().confirmarReserva(
          turnoId: 1,
          fecha: DateTime(2026, 11, 3),
          hora: '09:00',
        ),
        ErrorNoEncontrado,
      );

      expect(error.mensajeDeBackend,
          'El turno no está disponible para la fecha indicada.');
    });

    test('400 con mensaje EXACTO: hora fuera de la grilla de franjas (D-5)',
        () async {
      // Turno-1: grilla de 12 franjas de 15 min (09:00 … 11:45). «09:10» no
      // es una franja del turno → 400 demo con el detail EXACTO del brief.
      // (D-5: la hora la eligió el paciente y el backend la valida.)
      final repoM = repo();
      final error = await errorEsperado(
        () => repoM.confirmarReserva(
          turnoId: 1,
          fecha: DateTime(2026, 11, 11),
          hora: '09:10',
        ),
        ErrorDatosInvalidos,
      );

      expect(error.mensajeDeBackend,
          'La hora indicada no corresponde a la grilla del turno.');
      expect(error.status, 400);

      // El 400 demo no registra reserva ni quema id del correlativo.
      final rescate = await repoM.confirmarReserva(
        turnoId: 1,
        fecha: DateTime(2026, 11, 11),
        hora: '09:00:00', // formato de transporte 'HH:mm:ss' es aceptado
      );
      expect(rescate.id, 74924);
    });

    test('404 con mensaje EXACTO: corte RN-06 de hoy sin tiempo de ventanilla',
        () async {
      final repoM = ReservaRepoMock(
        ahora: () => DateTime(2026, 10, 28, 15, 0),
        datos: seedNormal(),
      );

      final error = await errorEsperado(
        () => repoM.confirmarReserva(
          turnoId: 1,
          fecha: DateTime(2026, 10, 28),
          hora: '09:15', // franja n.º 2 de la grilla, ya pasada de la ventanilla
        ),
        ErrorNoEncontrado,
      );

      expect(error.mensajeDeBackend,
          'El turno de hoy ya no admite reservas: no queda tiempo para presentarse en ventanilla.');
      expect(error.status, 404);
    });

    test('409 con mensaje EXACTO: especialidad requiere pase sin pase demo',
        () async {
      // Turno-6 (Psiquiatría, Viernes 09:00–12:00): 06/11 es viernes.
      final error = await errorEsperado(
        () => repo().confirmarReserva(
          turnoId: 6,
          fecha: DateTime(2026, 11, 6),
          hora: '09:00',
        ),
        ErrorConflicto,
      );

      expect(error.mensajeDeBackend,
          'La especialidad requiere un pase habilitado y vigente.');
      expect(error.status, 409);
    });

    test('con pase demo vigente la misma reserva tiene éxito', () async {
      final reserva = await repo(datos: DatosDemoReserva.conPasesDemo())
          .confirmarReserva(
        turnoId: 6,
        fecha: DateTime(2026, 11, 6),
        hora: '09:00',
      );

      expect(reserva.estado, EstadoReserva.RESERVADO);
      expect(reserva.numeroEnTurno, 1);
      expect(reserva.id, 74924);
    });

    test('409 con mensaje EXACTO: cupo agotado (Oftalmología, capacidad 1)',
        () async {
      // 29/10: el slot 14:00 se ve «libre» con la reserva demo de OTRO
      // paciente (no duplicado) — el POST demo revalida el cupo.
      final error = await errorEsperado(
        () => repo().confirmarReserva(
          turnoId: 2,
          fecha: DateTime(2026, 10, 29),
          hora: '14:00', // la franja única del turno-2
        ),
        ErrorConflicto,
      );

      expect(error.mensajeDeBackend,
          'El turno no tiene cupos disponibles para esa fecha.');
      expect(error.status, 409);
    });

    test('éxito: reserva con id autoincremental, estado RESERVADO y correlativo',
        () async {
      final repoM = repo();
      final reserva = await repoM.confirmarReserva(
        turnoId: 1,
        fecha: DateTime(2026, 11, 11),
        hora: '09:00',
      );

      expect(reserva.id, 74924);
      expect(reserva.turnoId, 1);
      expect(reserva.fecha, DateTime(2026, 11, 11));
      expect(reserva.numeroEnTurno, 1);
      expect(reserva.estado, EstadoReserva.RESERVADO);
      expect(reserva.medicoId, 1);
      expect(reserva.especialidadId, 1);
      expect(reserva.pacienteId, 1);
    });

    test('duplicado en vivo: misma turno+fecha dos veces → 409 EXACTO', () async {
      final repoM = repo();
      await repoM.confirmarReserva(
        turnoId: 1,
        fecha: DateTime(2026, 11, 11),
        hora: '09:00',
      );

      final error = await errorEsperado(
        () => repoM.confirmarReserva(
          turnoId: 1,
          fecha: DateTime(2026, 11, 11),
          hora: '09:00',
        ),
        ErrorConflicto,
      );

      expect(error.mensajeDeBackend,
          'Ya tienes una reserva para ese turno en esa fecha.');
      expect(error.status, 409);
    });

    test('otro paciente en la misma fecha NO es duplicado del demo, respeta cupo',
        () async {
      // Turno-4 (Jueves 08:00–12:00, capacidad 16): la duplicidad demo es
      // por PACIENTE — reservar 29/10 (jueves) del turno-4 está permitido.
      final reserva = await repo().confirmarReserva(
        turnoId: 4,
        fecha: DateTime(2026, 10, 29),
        hora: '08:00', // franja n.º 1 del turno-4
      );

      expect(reserva.estado, EstadoReserva.RESERVADO);
      expect(reserva.numeroEnTurno, 1);
    });
  });

  // ===========================================================================
  // Lectura — `obtenerReservasPaciente` (interfaz unificada §2.1 · RF-10)
  // ===========================================================================
  group('ReservaRepoMock · obtenerReservasPaciente (lectura del paciente)', () {
    test('historial completo del paciente demo: próximas y pasadas, recientes primero',
        () async {
      final reservas = await repo()
          .obtenerReservasPaciente('pac-01');

      // Próximas demo (MS-74922 / MS-74921) y pasadas (hace 7/30/60 días),
      // del más reciente al más antiguo.
      expect(reservas.map((reserva) => reserva.id),
          [74922, 74921, 74170, 73152, 72980]);

      // MS-74921: núm. 7 del turno-1 (Terapia), 28/10 — ítem del checklist.
      expect(reservas[1].turnoId, 1);
      expect(reservas[1].numeroEnTurno, 7);
      expect(reservas[1].fecha, DateTime(2026, 10, 28, 10, 30));
      expect(reservas[1].estado, EstadoReserva.RESERVADO);
      expect(reservas[1].medicoId, 1);
      expect(reservas[1].especialidadId, 1);

      // Pasadas demo relativas al mismo reloj fijo (hace 7/30/60 días).
      expect(reservas[2].id, 74170);
      expect(reservas[2].fecha, DateTime(2026, 10, 19, 10, 30));
      expect(reservas[2].numeroEnTurno, 6);
      expect(reservas[3].id, 73152);
      expect(reservas[3].fecha, DateTime(2026, 9, 26, 9, 0));
      expect(reservas[4].id, 72980);
      expect(reservas[4].fecha, DateTime(2026, 8, 27, 16, 30));
    });

    test('acepta el id numérico del formato web como identidad del paciente',
        () async {
      final porTexto = await repo().obtenerReservasPaciente('pac-01');
      final porNumero = await repo().obtenerReservasPaciente('1');

      expect(porNumero.map((reserva) => reserva.id), porTexto.map((r) => r.id));
    });

    test(
        'acepta el usuarioId de la sesión demo del login (alias CU 1.1, RN-08)',
        () async {
      // `SesionRepoDemo` devuelve `usuarioId: 'demo-0000-0000'`: en modo
      // demo, tras el login, el shell pasa ESE id al VM del portal (el id
      // se lee LAZY al montar cada vista, no en la construcción del
      // router: app.dart arma el router pre-login) — el recorrido demo
      // post-login debe seguir mostrando MS-74921 (mismo seed). En modo
      // HTTP el id es irrelevante por RN-08: el backend resuelve al
      // paciente autenticado por token.
      final porTexto = await repo().obtenerReservasPaciente('pac-01');
      final porSesion =
          await repo().obtenerReservasPaciente('demo-0000-0000');

      expect(porSesion.map((reserva) => reserva.id), porTexto.map((r) => r.id));
      expect(porSesion.map((reserva) => reserva.id),
          [74922, 74921, 74170, 73152, 72980]);
    });

    test('solo devuelve las reservas del paciente pedido', () async {
      final reservas = await repo().obtenerReservasPaciente('otro-paciente');

      expect(reservas, isEmpty);
    });

    test('la reserva confirmada en vivo entra en la lectura (estado del mock)',
        () async {
      final repoM = repo();
      final nueva = await repoM.confirmarReserva(
        turnoId: 1,
        fecha: DateTime(2026, 11, 11),
        hora: '09:00',
      );

      final reservas = await repoM.obtenerReservasPaciente('pac-01');

      expect(reservas.first.id, nueva.id); // recientes primero
      expect(reservas.first.fecha, DateTime(2026, 11, 11, 9, 0));
      expect(reservas.map((reserva) => reserva.id),
          [74924, 74922, 74921, 74170, 73152, 72980]);
    });

    test('la lectura es una lista inmutable (estado del mock no manipulable)',
        () async {
      final reservas = await repo().obtenerReservasPaciente('pac-01');

      expect(() => reservas.clear(), throwsA(isA<UnsupportedError>()));
    });
  });

  // ===========================================================================
  // Lectura con búsqueda — `historialReservasPaciente` (RF-10 §5.2, filters)
  // ===========================================================================
  //
  // Historial demo con el reloj fijo (recientes primero):
  //  · 74922 — turno-1 (Terapia, especialidad 1), 04/11 09:00 n.º 1
  //  · 74921 — turno-1 (Terapia, especialidad 1), 28/10 10:30 n.º 7
  //  · 74170 — turno-1 (Terapia), hace 7 días: 19/10 10:30 n.º 6
  //  · 73152 — turno-2 (Oftalmología, especialidad 2), 26/09 09:00 n.º 2
  //  · 72980 — turno-7 (Psicología, especialidad 5), 27/08 16:30 n.º 3
  group('ReservaRepoMock · historialReservasPaciente (RF-10 con filtros)', () {
    test('sin filtros ⇒ historial COMPLETO, idéntico a '
        'obtenerReservasPaciente (recientes primero)', () async {
      final sinFiltros = await repo().historialReservasPaciente('pac-01');
      final lecturaBase = await repo().obtenerReservasPaciente('pac-01');

      expect(sinFiltros.map((r) => r.id), [74922, 74921, 74170, 73152, 72980]);
      expect(sinFiltros.map((r) => r.id), lecturaBase.map((r) => r.id));
    });

    test('Terapia = 1: próximas y pasada del turno-1, recientes primero',
        () async {
      final reservas = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (especialidadId: 1, desde: null, hasta: null, orden: null),
      );

      // 74923 es de OTRO paciente (se descarta por identidad, como siempre).
      expect(reservas.map((r) => r.id), [74922, 74921, 74170]);
      expect(reservas.every((r) => r.especialidadId == 1), isTrue);
    });

    test('Oftalmología = 2 y Psicología = 5: una pasada cada una', () async {
      final oftalmologia = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (especialidadId: 2, desde: null, hasta: null, orden: null),
      );
      final psicologia = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (especialidadId: 5, desde: null, hasta: null, orden: null),
      );

      expect(oftalmologia.map((r) => r.id), [73152]);
      expect(psicologia.map((r) => r.id), [72980]);
    });

    test('especialidad sin reservas del paciente (Cardiología = 7) ⇒ vacío '
        '(igual que el backend: filtra y responde vacío)', () async {
      final reservas = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (especialidadId: 7, desde: null, hasta: null, orden: null),
      );

      expect(reservas, isEmpty);
    });

    test('rango INCLUSIVO en AMBOS bordes: desde=hasta=19/10 trae solo la '
        'reserva del borde (74170)', () async {
      final reservas = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (
          especialidadId: null,
          desde: DateTime(2026, 10, 19),
          hasta: DateTime(2026, 10, 19),
          orden: null,
        ),
      );

      expect(reservas.map((r) => r.id), [74170]);
    });

    test('el rango IGNORA la hora de la franja (parte-date): con '
        'hasta=28/10 entra 74921 aunque su franja es 10:30', () async {
      final reservas = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (
          especialidadId: null,
          desde: null,
          hasta: DateTime(2026, 10, 28), // medianoche del día del borde
          orden: null,
        ),
      );

      // 10:30 > medianoche y aun así entra: la comparación es por
      // parte-date (§5.2). Recientes primero (orden default).
      expect(reservas.map((r) => r.id), [74921, 74170, 73152, 72980]);
    });

    test('rango 27/08..19/10: solo pasadas (bordes inclusivos), sin próximas',
        () async {
      final reservas = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (
          especialidadId: null,
          desde: DateTime(2026, 8, 27), // borde: 72980 entra
          hasta: DateTime(2026, 10, 19), // borde: 74170 entra
          orden: null,
        ),
      );

      expect(reservas.map((r) => r.id), [74170, 73152, 72980]);
    });

    test('desde=19/10 sin hasta: últimas próximas + pasada reciente', () async {
      final reservas = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (
          especialidadId: null,
          desde: DateTime(2026, 10, 19),
          hasta: null,
          orden: null,
        ),
      );

      expect(reservas.map((r) => r.id), [74922, 74921, 74170]);
    });

    test('orden ascendente ⇒ antiguas primero (inverso del default)', () async {
      final ascendente = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (
          especialidadId: null,
          desde: null,
          hasta: null,
          orden: OrdenHistorial.ascendente,
        ),
      );
      final descendente = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (
          especialidadId: null,
          desde: null,
          hasta: null,
          orden: OrdenHistorial.descendente,
        ),
      );

      expect(ascendente.map((r) => r.id),
          [72980, 73152, 74170, 74921, 74922]);
      expect(descendente.map((r) => r.id), [74922, 74921, 74170, 73152, 72980]);
      // El default (sin orden) equivale al DESC explícito.
      final sinOrden = await repo().historialReservasPaciente('pac-01');
      expect(sinOrden.map((r) => r.id), descendente.map((r) => r.id));
    });

    test('filtros COMBINADOS: especialidad 1 + desde 26/10 + ASC', () async {
      final reservas = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (
          especialidadId: 1,
          desde: DateTime(2026, 10, 26), // 74170 (19/10) queda fuera
          hasta: null,
          orden: OrdenHistorial.ascendente,
        ),
      );

      expect(reservas.map((r) => r.id), [74921, 74922]); // antiguas primero
    });

    test('la reserva confirmada EN VIVO entra en el historial filtrado',
        () async {
      final repoM = repo();
      final nueva = await repoM.confirmarReserva(
        turnoId: 1,
        fecha: DateTime(2026, 11, 11),
        hora: '09:00',
      );

      final reservas = await repoM.historialReservasPaciente(
        'pac-01',
        filtros: (
          especialidadId: 1,
          desde: DateTime(2026, 11, 11),
          hasta: DateTime(2026, 11, 11),
          orden: null,
        ),
      );

      expect(reservas.map((r) => r.id), [nueva.id]); // borde inclusivo
    });

    test('paciente no-demo ⇒ vacío (con filtros o sin ellos)', () async {
      final repoM = repo();

      expect(await repoM.historialReservasPaciente('otro-paciente'), isEmpty);
      expect(
        await repoM.historialReservasPaciente(
          'otro-paciente',
          filtros: (especialidadId: 1, desde: null, hasta: null, orden: null),
        ),
        isEmpty,
      );
    });

    test('la lectura filtrada es una lista inmutable', () async {
      final reservas = await repo().historialReservasPaciente(
        'pac-01',
        filtros: (especialidadId: 1, desde: null, hasta: null, orden: null),
      );

      expect(() => reservas.clear(), throwsA(isA<UnsupportedError>()));
    });
  });
}

// ---------------------------------------------------------------------------
// Helpers de test
// ---------------------------------------------------------------------------

TurnoReservable _turnoDe(int id) {
  final turno = seedNormal()
      .turnos
      .firstWhere((t) => t.id == id, orElse: () => throw StateError('turno $id'));
  return turno;
}

extension _OrdenPorHora on List<HorarioDisponible> {
  bool get isSortedByHora {
    for (var i = 1; i < length; i++) {
      if (this[i - 1].hora.compareTo(this[i].hora) > 0) return false;
    }
    return true;
  }
}
