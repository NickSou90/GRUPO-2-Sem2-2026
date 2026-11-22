import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/datos_demo_reserva.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';

import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/filtro_historial.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/domain/models/turno.dart' show DiaSemana, EstadoTurno;
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view_model.dart';

/// Tests del VM móvil del wizard contra la INTERFAZ UNIFICADA (M1.4 del
/// plan Móvil 4 §2.1): la agenda sale de la cascada del repo
/// (`cargarCatalogo → listarTurnosHabilitados → horariosDeTurno`) y el alta
/// por la firma congelada `confirmarReserva({turnoId, fecha, hora})` (D-5).
///
/// Reloj fijo: domingo 1/11/2026 a las 08:00 (los seeds del mock quedan
/// todos a futuro y las fechas del horizonte son deterministas).
/// Seeds del mock re-semillado: MS-74921 (11/4 10:30 n.º 7) y MS-74922
/// (11/11 09:00 n.º 1) ocupan franjas del turno-1; el alta nueva llega con
/// id 74924 (autoincremental, demo).
final ahoraFija = DateTime(2026, 11, 1, 8);

ReservaRepoMock repoMock({DatosDemoReserva? datos}) =>
    ReservaRepoMock(ahora: () => ahoraFija, datos: datos);

/// Seed base demo (turnos.js re-semillado del móvil) para variantes custom.
DatosDemoReserva seedBase() => DatosDemoReserva.demo(ahora: () => ahoraFija);

/// Variante de test del seed: turnos/ocupación custom sobre el catálogo
/// base (el `ReservaRepoMock` inyecta `datos` exactos, sin enriquecer).
DatosDemoReserva seedCon({
  List<TurnoReservable>? turnos,
  List<ReservaDemo> reservas = const [],
  Map<int, DateTime> suspensiones = const {},
}) {
  final base = seedBase();
  return DatosDemoReserva(
    especialidades: base.especialidades,
    consultorios: base.consultorios,
    turnos: turnos ?? base.turnos,
    reservasDemo: reservas,
    pases: base.pases,
    suspensiones: suspensiones,
    paciente: base.paciente,
    idPaciente: base.idPaciente,
    idPrimeraReservaNueva: base.idPrimeraReservaNueva,
  );
}

/// Repo falso de CREACIÓN (interfaz unificada): delega la LECTURA en el
/// mock real (agenda viva/estados) y captura cada `confirmarReserva`,
/// pudiendo forzar un error tipado o un futuro pendiente (doble envío).
class _RepoCreacion implements ReservaRepo {
  _RepoCreacion({this.reserva, this.rechazo, this.pendiente})
      : _interior = repoMock();

  final ReservaRepo _interior;
  final Reserva? reserva;
  final ApiError? rechazo;
  final Completer<Reserva>? pendiente;

  int llamadas = 0;
  int llamadasHorarios = 0;
  /// Lecturas del lote de agenda y los turnos de cada una (CU 2.2, E2).
  final lotesAgenda = <List<int>>[];
  int? turnoIdRecibido;
  DateTime? fechaRecibida;
  String? horaRecibida;

  @override
  Future<CatalogoReserva> cargarCatalogo() => _interior.cargarCatalogo();

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() =>
      _interior.listarTurnosHabilitados();

  @override
  Future<Map<int, List<DiaDisponible>>> agendasDeTurnos(
    List<TurnoReservable> turnos, {
    DateTime? desde,
    DateTime? hasta,
  }) async {
    lotesAgenda.add([for (final turno in turnos) turno.id]);
    return {
      for (final turno in turnos) turno.id: await horariosDeTurno(turno),
    };
  }

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) async {
    llamadasHorarios++;
    return _interior.horariosDeTurno(turno);
  }

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) {
    llamadas++;
    turnoIdRecibido = turnoId;
    fechaRecibida = fecha;
    horaRecibida = hora;
    final rechazoLocal = rechazo;
    if (rechazoLocal != null) throw rechazoLocal;
    final pendienteAux = pendiente;
    return pendienteAux != null ? pendienteAux.future : Future.value(reserva!);
  }

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() =>
      _interior.datosDelPaciente();

  @override
  Future<List<Reserva>> obtenerReservasPaciente(String pacienteId) =>
      _interior.obtenerReservasPaciente(pacienteId);

  /// RF-09 (contrato actualizado): estos fakes NO ejercitan la
  /// cancelación; una llamada real rompe el test a propósito.
  @override
  Future<void> cancelarReserva(
    String pacienteId, {
    required int reservaId,
  }) async {
    throw UnimplementedError('RF-09 no se ejercita en estos tests');
  }

  @override
  Future<List<Reserva>> historialReservasPaciente(
    String pacienteId, {
    FiltroHistorialReservas? filtros,
  }) =>
      _interior.historialReservasPaciente(pacienteId, filtros: filtros);
}

Reserva _reservaFija() => Reserva(
      id: 74990,
      turnoId: 1,
      fecha: DateTime(2026, 11, 18, 9),
      numeroEnTurno: 1,
      estado: EstadoReserva.RESERVADO,
      medicoId: 1,
      especialidadId: 1,
      pacienteId: 1,
    );

HorarioDisponible _horarioTerapia({
  DateTime? fecha,
  String hora = '09:00',
  int numero = 1,
}) =>
    HorarioDisponible(
      turnoId: 1,
      fecha: fecha ?? DateTime(2026, 11, 18),
      hora: hora,
      numero: numero,
    );

void main() {
  ReservarOrdenMovilViewModel modelo({ReservaRepo? repositorio}) =>
      ReservarOrdenMovilViewModel(repositorio: repositorio ?? repoMock());

  test('La máquina arranca cargando y el catálogo sale de los turnos demo',
      () async {
    final vm = modelo();
    expect(vm.cargandoDisponibilidad, isTrue);

    await vm.cargar();

    expect(vm.listo, isTrue);
    expect(vm.cargandoDisponibilidad, isFalse);
    // Derivadas de los turnos (NO del catálogo pelado), orden de los turnos.
    expect(vm.especialidades, [
      'Terapia',
      'Oftalmología',
      'Pediatría',
      'Psiquiatría',
      'Psicología',
      'Urología',
    ]);
    expect(vm.especialidad, isNull);
    expect(vm.medico, isNull);
    expect(vm.horario, isNull);
    expect(vm.seleccionCompleta, isFalse);
  });

  test('Paso 2 · la especialidad provee médicos ordenados por próximo', () async {
    final vm = modelo();
    await vm.cargar();

    await vm.elegirEspecialidad('Terapia');

    expect(
      vm.medicos.map((medico) => medico.nombre),
      ['Dr. Orlando Fernández', 'Dr. Felipe Benítez'],
    );
    // Identidad del contrato: id INT del médico (dominio 100 % int).
    expect(vm.medicos.map((medico) => medico.id), [1, 2]);
    // Próximo disponible de cada tarjeta (fecha + hora del horario).
    expect(vm.medicos[0].proximo!.fecha, DateTime(2026, 11, 4));
    expect(vm.medicos[0].proximo!.fechaHora, DateTime(2026, 11, 4, 9));
    expect(vm.medicos[1].proximo!.fechaHora, DateTime(2026, 11, 5, 8));
    // La ocupación demo quita 2 slots del turno-1 (MS-74921 y MS-74922):
    // 4 miércoles con 12 números menos la ocupación.
    expect(vm.medicos[0].totalHorarios, 46);
    expect(vm.medicos[1].totalHorarios, 64);
  });

  test('Los médicos sin disponibilidad van al final de la lista', () async {
    // Terapia suspē un turno DESDE HOY: nada reservable en 28 días.
    final vm = modelo(
      repositorio: repoMock(
        datos: seedCon(
          turnos: [
            const TurnoReservable(
              id: 21,
              medicoId: 1,
              especialidadId: 1,
              consultorioId: 3,
              diaSemana: DiaSemana.MARTES,
              horaInicio: '09:00:00',
              horaFin: '12:00:00',
              estado: EstadoTurno.HABILITADO,
              capacidadMaxima: 8,
              nombreMedico: 'Dr. Orlando Fernández',
              nombreEspecialidad: 'Terapia',
              nombreConsultorio: 'Consultorio 3',
            ),
            const TurnoReservable(
              id: 22,
              medicoId: 2,
              especialidadId: 1,
              consultorioId: 2,
              diaSemana: DiaSemana.MIERCOLES,
              horaInicio: '09:00:00',
              horaFin: '12:00:00',
              estado: EstadoTurno.HABILITADO,
              capacidadMaxima: 8,
              nombreMedico: 'Dr. Felipe Benítez',
              nombreEspecialidad: 'Terapia',
              nombreConsultorio: 'Consultorio 2',
            ),
          ],
          suspensiones: {22: DateTime(2026, 11, 1)},
        ),
      ),
    );
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');

    expect(
      vm.medicos.map((medico) => medico.nombre),
      ['Dr. Orlando Fernández', 'Dr. Felipe Benítez'],
    );
    expect(vm.medicos[0].proximo, isNotNull);
    // Sin disponibilidad: próximo null (tarjeta con la leyenda del mock).
    expect(vm.medicos[1].proximo, isNull);
    expect(vm.medicos[1].totalHorarios, 0);
  });

  test('Reset en cascada: especialidad borra médico y horario', () async {
    final vm = modelo();
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());
    expect(vm.seleccionCompleta, isTrue);

    await vm.elegirEspecialidad('Pediatría');

    expect(vm.especialidad, 'Pediatría');
    expect(vm.medico, isNull);
    expect(vm.horario, isNull);
    expect(vm.dias, isEmpty);
    expect(vm.seleccionCompleta, isFalse);
    // Médicos nuevos de la especialidad, ordenados por próximo.
    expect(
      vm.medicos.map((medico) => medico.nombre),
      // Ramírez (jueves 5/11) antes que Ortega (viernes 6/11).
      ['Dr. Enrique Ramírez', 'Dra. María Ortega'],
    );
  });

  test('Elegir médico borra el horario y sirve las fechas', () async {
    final vm = modelo();
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());

    // Elegir OTRO médico (misma especialidad): horario fuera, fechas nuevas.
    await vm.elegirMedico(vm.medicos[1]);

    expect(vm.horario, isNull);
    expect(vm.medico!.nombre, 'Dr. Felipe Benítez');
    expect(vm.dias, isNotEmpty);
    expect(vm.dias.first.fecha, DateTime(2026, 11, 5));
    expect(vm.listo, isTrue);
  });

  test('Las fechas del médico van asc y por consultorio con horas asc',
      () async {
    final vm = modelo();
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);

    final dias = vm.dias;
    // 4 miércoles dentro de las próximas 4 semanas.
    expect(
      dias.map((dia) => dia.fecha),
      [
        DateTime(2026, 11, 4),
        DateTime(2026, 11, 11),
        DateTime(2026, 11, 18),
        DateTime(2026, 11, 25),
      ],
    );
    // 11-04: 12 slots del turno-1 menos el MS-74921 (número 7, 10:30).
    expect(dias[0].total, 11);
    expect(dias[0].grupos.single.consultorio, 'Consultorio 3');
    final horasDelPrimero = dias[0].grupos.single.horarios;
    expect(horasDelPrimero.first.hora, '09:00');
    expect(horasDelPrimero.first.numero, 1);
    // La franja del MS-74921 (número 7, 10:30) NO se ofrece.
    expect(
      horasDelPrimero.any((slot) => slot.numero == 7 || slot.hora == '10:30'),
      isFalse,
    );
    // Horas asc dentro del grupo: la de 15 min saltea la 10:30 ocupada.
    expect(
      horasDelPrimero.map((slot) => slot.hora),
      const [
        '09:00', '09:15', '09:30', '09:45', '10:00', '10:15',
        '10:45', '11:00', '11:15', '11:30', '11:45',
      ],
    );
  });

  test('Confirmar sin selección: mensaje del mockup y CERO llamadas al repo',
      () async {
    final repo = _RepoCreacion();
    final vm = modelo(repositorio: repo);
    await vm.cargar();

    final resultado = await vm.confirmarReserva();

    expect(resultado, isNull);
    expect(repo.llamadas, 0);
    expect(vm.mensajeError, ReservarOrdenMovilViewModel.mensajeSinSeleccion);
    expect(vm.enviando, isFalse);
  });

  test('Confirmar feliz: va al repo con el horario elegido y arma el paquete',
      () async {
    final repo = _RepoCreacion(reserva: _reservaFija());
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);
    final horario = _horarioTerapia();
    vm.elegirHorario(horario);

    final datos = await vm.confirmarReserva();

    // Firma unificada del contrato (D-5): {turnoId int, fecha, hora
    // 'HH:mm:ss'} — el paciente lo resuelve el repo de la demo (RN-08), el
    // parámetro `pacienteId` del VM queda solo como identidad de contexto.
    expect(datos, isNotNull);
    expect(datos!.reserva.id, 74990);
    expect(datos.reserva.estado.etiqueta, 'Confirmada');
    expect(datos.horaInicioTurno, '09:00');
    expect(repo.llamadas, 1);
    expect(repo.turnoIdRecibido, 1);
    expect(
      repo.fechaRecibida,
      DateTime(2026, 11, 18),
      reason: 'La fecha viaja como día (yyyy-MM-dd en transporte).',
    );
    expect(
      repo.horaRecibida,
      '09:00:00',
      reason: 'La hora viaja en formato de transporte HH:mm:ss (D-5).',
    );
    // Nombres por CONTEXTO del turno de la cascada (nada embebido).
    expect(datos.nombreEspecialidad, 'Terapia');
    expect(datos.nombreMedico, 'Dr. Orlando Fernández');
    expect(datos.nombreConsultorio, 'Consultorio 3');
    expect(datos.datosPaciente!.nombre, 'Romina Oliveira');
    expect(vm.mensajeError, isNull);
    expect(vm.enviando, isFalse);
  });

  test('Confirmar con turnos sin nombre de especialidad (HTTP): el paquete '
      'lleva el nombre del catálogo, no «Especialidad #<id>»', () async {
    // Con HTTP el turno solo trae `especialidadId`.
    final sinNombre = [
      for (final turno in seedBase().turnos)
        TurnoReservable(
          id: turno.id,
          medicoId: turno.medicoId,
          especialidadId: turno.especialidadId,
          consultorioId: turno.consultorioId,
          diaSemana: turno.diaSemana,
          horaInicio: turno.horaInicio,
          horaFin: turno.horaFin,
          estado: turno.estado,
          capacidadMaxima: turno.capacidadMaxima,
          nombreMedico: turno.nombreMedico,
          nombreConsultorio: turno.nombreConsultorio,
        ),
    ];
    final vm = modelo(repositorio: repoMock(datos: seedCon(turnos: sinNombre)));
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());

    final datos = await vm.confirmarReserva();

    expect(datos, isNotNull);
    expect(datos!.nombreEspecialidad, 'Terapia');
  });

  test('Doble envío protegido: mientras `enviando` el segundo envío no pasa',
      () async {
    final pendiente = Completer<Reserva>();
    final repo = _RepoCreacion(pendiente: pendiente);
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());

    final primerEnvio = vm.confirmarReserva();
    expect(vm.enviando, isTrue);

    final segundoEnvio = await vm.confirmarReserva();
    expect(segundoEnvio, isNull);
    expect(repo.llamadas, 1);

    pendiente.complete(_reservaFija());
    final datos = await primerEnvio;
    expect(datos!.reserva.id, 74990);
    expect(vm.enviando, isFalse);
  });

  test('CU 2.2 · elegir especialidad lee la agenda de TODOS sus turnos en UNA '
      'llamada; elegir médico, en otra', () async {
    final repo = _RepoCreacion();
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    final turnosTerapia = [
      for (final turno in await repo.listarTurnosHabilitados())
        if (turno.especialidadId == 1) turno.id,
    ];

    await vm.elegirEspecialidad('Terapia');

    expect(repo.lotesAgenda, hasLength(1));
    expect(repo.lotesAgenda.single, unorderedEquals(turnosTerapia));
    expect(vm.medicos, hasLength(2));

    await vm.elegirMedico(vm.medicos.first);

    expect(repo.lotesAgenda, hasLength(2));
    expect(
      repo.lotesAgenda.last,
      unorderedEquals(vm.medicos.first.turnos.map((t) => t.id)),
    );
    expect(vm.dias, isNotEmpty);
  });

  test('409: banner con mensajeDeBackend, horario limpio y fechas re-render',
      () async {
    final repo = _RepoCreacion(
      rechazo: const ErrorConflicto(
        'La hora seleccionada ya no está disponible para esa fecha.',
        409,
      ),
    );
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    final llamadasAlElegir = repo.llamadasHorarios; // agenda de la especialidad
    await vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());

    final resultado = await vm.confirmarReserva();

    expect(resultado, isNull);
    expect(vm.mensajeError,
        'La hora seleccionada ya no está disponible para esa fecha.');
    // Invalidación §5: la agenda se re-renderizó (re-consulta al repo).
    expect(repo.llamadasHorarios, greaterThan(llamadasAlElegir));
    expect(vm.horario, isNull);
    expect(vm.dias, isNotEmpty);
    // El envío terminó: el botón vuelve a habilitarse.
    expect(vm.enviando, isFalse);
    expect(repo.llamadas, 1);
  });

  test('404: banner con detalle y misma invalidez que el 409', () async {
    final repo = _RepoCreacion(
      rechazo: const ErrorNoEncontrado(
        'El turno no está disponible para la fecha indicada.',
        404,
      ),
    );
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);

    final resultado = await vm.confirmarReserva();
    // Sin horario elegido el envío ni siquiera va al repo: el banner es el del
    // mockup de selección incompleta.
    expect(resultado, isNull);
    expect(vm.mensajeError, ReservarOrdenMovilViewModel.mensajeSinSeleccion);
    expect(repo.llamadas, 0);

    // Con horario sí llega al repo y el 404 sale en el banner.
    vm.elegirHorario(_horarioTerapia());
    final conSeleccion = await vm.confirmarReserva();
    expect(conSeleccion, isNull);
    expect(vm.mensajeError,
        'El turno no está disponible para la fecha indicada.');
    expect(vm.horario, isNull);
    expect(vm.dias, isNotEmpty);
    expect(vm.enviando, isFalse);
  });

  test('Elegir un horario borra el banner de error (mismo flujo del mock)',
      () async {
    final repo = _RepoCreacion(
      rechazo: const ErrorConflicto(
          'La especialidad requiere un pase habilitado y vigente.', 409),
    );
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());
    await vm.confirmarReserva();
    expect(vm.mensajeError, isNotNull);

    vm.elegirHorario(_horarioTerapia(hora: '09:15', numero: 2));

    expect(vm.mensajeError, isNull);
    expect(vm.horario!.hora, '09:15');
  });

  // ─── Ocupación VIVA compartida (revisión F1, absorbida por el mock) ──────

  test('F1 · tras el alta, el slot reservado YA NO se ofrece en el re-render',
      () async {
    final repo = repoMock();
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);
    final slotLibre = vm.dias
        .byFecha(DateTime(2026, 11, 18))
        .grupos
        .single
        .horarios
        .firstWhere((slot) => slot.numero == 1);

    // Alta feliz por el MOCK compartido (firme unificada, como hace el
    // wizard): el id del correlativo demo es determinista.
    final reserva = await repo.confirmarReserva(
      turnoId: slotLibre.turnoId,
      fecha: slotLibre.fecha,
      hora: slotLibre.horaTransporte,
    );
    expect(reserva.id, 74924);

    // Re-render (el VM re-consulta la agenda al repo): la franja 09:00 ya
    // no está y el total del día baja a 11.
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);
    final diaReconsultado = vm.dias.byFecha(DateTime(2026, 11, 18));
    expect(diaReconsultado.total, 11);
    expect(
      diaReconsultado.grupos.single.horarios.any(
        (slot) => slot.numero == 1 || slot.hora == '09:00',
      ),
      isFalse,
    );
    // Y el total de horarios libres del médico también bajó (46 → 45).
    expect(vm.medicos.first.totalHorarios, 45);
  });

  test('F1 · ocupación externa (409): el slot conflictivo se descuenta',
      () async {
    // OTRO paciente ocupa la franja del 18/11 con un seed extra (la misma
    // situación que provocaría el 409 en la recorrida): el re-render del
    // mock refleja el estado post-conflicto.
    final base = seedBase();
    final conOcupacion = DatosDemoReserva(
      especialidades: base.especialidades,
      consultorios: base.consultorios,
      turnos: base.turnos,
      reservasDemo: [
        ...base.reservasDemo,
        ReservaDemo(
          id: 74990,
          turnoId: 1,
          pacienteId: 2,
          fecha: DateTime(2026, 11, 18),
          hora: '10:15',
          numero: 6,
        ),
      ],
      pases: base.pases,
      suspensiones: base.suspensiones,
      paciente: base.paciente,
      idPaciente: base.idPaciente,
      idPrimeraReservaNueva: base.idPrimeraReservaNueva,
    );
    final vm = modelo(repositorio: repoMock(datos: conOcupacion));
    await vm.cargar();
    await vm.elegirEspecialidad('Terapia');
    await vm.elegirMedico(vm.medicos.first);

    final dia = vm.dias.byFecha(DateTime(2026, 11, 18));
    expect(dia.total, 11);
    expect(
      dia.grupos.single.horarios.any(
        (slot) => slot.numero == 6 || slot.hora == '10:15',
      ),
      isFalse,
    );
  });
}

extension on List<DiaDisponible> {
  /// Día de la agenda con la fecha dada (con la fecha a medianoche).
  DiaDisponible byFecha(DateTime fecha) => firstWhere(
        (dia) =>
            dia.fecha.year == fecha.year &&
            dia.fecha.month == fecha.month &&
            dia.fecha.day == fecha.day,
      );
}
