import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/datos_demo_disponibilidad.dart';
import 'package:medisync/data/repositories/datos_demo_paciente.dart';
import 'package:medisync/data/repositories/datos_demo_turnos.dart';
import 'package:medisync/data/repositories/reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/reserva_paciente.dart';
import 'package:medisync/domain/models/turno.dart' show DiaSemana;
import 'package:medisync/ui/paciente/movil/reservar_orden/reservar_orden_movil_view_model.dart';

/// Repo de CREACIÓN falso (éxito con dato fijo, rechazo con el error del
/// contrato o futuro pendiente); registra cada llamada de `reservarHorario`.
class _RepoCreacion implements ReservaRepo {
  _RepoCreacion({this.reserva, this.rechazo, this.pendiente});

  final ReservaPaciente? reserva;
  final Exception? rechazo;
  final Completer<ReservaPaciente>? pendiente;

  int llamadas = 0;
  String? pacienteIdRecibido;
  HorarioDisponible? horarioRecibido;

  @override
  Future<ReservaPaciente> reservarHorario({
    required String pacienteId,
    required HorarioDisponible horario,
  }) {
    llamadas++;
    pacienteIdRecibido = pacienteId;
    horarioRecibido = horario;
    final rechazoLocal = rechazo;
    if (rechazoLocal != null) throw rechazoLocal;
    final pendienteAux = pendiente;
    return pendienteAux != null ? pendienteAux.future : Future.value(reserva);
  }

  @override
  Future<List<ReservaPaciente>> obtenerReservasPaciente(String pacienteId) async =>
      const [];
}

ReservaPaciente _reservaFija() => ReservaPaciente(
  id: 'MS-C0DE0A50',
  turnoId: 'turno-1',
  pacienteId: pacienteDemoId,
  medico: 'Dr. Orlando Fernández',
  especialidad: 'Terapia',
  consultorio: 'Consultorio 3',
  fecha: DateTime(2026, 11, 18, 9, 0),
  numero: 1,
);

/// Disponibilidad demo con contador de recargas de fechas: verifica la
/// INVALIDACIÓN tras error (`diasDeMedico` re-ejecutada, §5 del plan).
class DisponibilidadContada extends DisponibilidadDemo {
  DisponibilidadContada({super.turnos, super.ocupadas, super.ahora});

  int recargasDeFechas = 0;

  @override
  List<DiaAgenda> diasDeMedico(MedicoAgenda medico) {
    recargasDeFechas++;
    return super.diasDeMedico(medico);
  }
}

HorarioDisponible _horarioTerapia({
  DateTime? fecha,
  String hora = '09:00',
  int numero = 1,
}) =>
    HorarioDisponible(
      turnoId: 'turno-1',
      fecha: fecha ?? DateTime(2026, 11, 18),
      hora: hora,
      numero: numero,
    );

void main() {
  // Reloj fijo: domingo 1/11/2026 a las 08:00 (los seeds del mock quedan
  // todos a futuro y las fechas del horizonte son deterministas).
  final ahoraFija = DateTime(2026, 11, 1, 8);

  ReservarOrdenMovilViewModel modelo({
    ReservaRepo? repositorio,
    DisponibilidadDemo? disponibilidad,
  }) => ReservarOrdenMovilViewModel(
    repositorio: repositorio,
    disponibilidad: disponibilidad ?? DisponibilidadDemo(ahora: () => ahoraFija),
  );

  test('La máquina arranca cargando y el catálogo sale de los turnos demo',
      () async {
    final vm = modelo();
    expect(vm.cargandoDisponibilidad, isTrue);

    await vm.cargar();

    expect(vm.listo, isTrue);
    expect(vm.cargandoDisponibilidad, isFalse);
    // Derivadas de los turnos (NO del catálogo), orden de los turnos.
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

    vm.elegirEspecialidad('Terapia');

    expect(
      vm.medicos.map((medico) => medico.nombre),
      ['Dr. Orlando Fernández', 'Dr. Felipe Benítez'],
    );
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
    // Terapia con el turno suspendido desde HOY: nada reservable en 28 días.
    final vm = modelo(
      disponibilidad: DisponibilidadDemo(
        // La lista lleva un DateTime (suspensión) → no puede ser const.
        turnos: [
          const TurnoDemo(
            id: 'turno-y',
            diaSemana: DiaSemana.MARTES,
            horaInicio: '09:00',
            horaFin: '12:00',
            medico: 'Dr. Orlando Fernández',
            especialidad: 'Terapia',
            consultorio: 'Consultorio 3',
            maxNumeros: 8,
          ),
          TurnoDemo(
            id: 'turno-x',
            diaSemana: DiaSemana.MIERCOLES,
            horaInicio: '09:00',
            horaFin: '12:00',
            medico: 'Dr. Felipe Benítez',
            especialidad: 'Terapia',
            consultorio: 'Consultorio 2',
            maxNumeros: 8,
            suspension: SuspensionTurnoDemo(desde: DateTime(2026, 11, 1)),
          ),
        ],
        ahora: () => ahoraFija,
      ),
    );
    await vm.cargar();
    vm.elegirEspecialidad('Terapia');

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
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());
    expect(vm.seleccionCompleta, isTrue);

    vm.elegirEspecialidad('Pediatría');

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
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());

    // Elegir OTRO médico (misma especialidad): horario fuera, fechas nuevas.
    vm.elegirMedico(vm.medicos[1]);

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
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);

    final dias = vm.dias;
    // 4 miércoles dentro de las próximas 4 semanas.
    expect(
      dias.map((dia) => dia.fecha),
      [DateTime(2026, 11, 4), DateTime(2026, 11, 11), DateTime(2026, 11, 18), DateTime(2026, 11, 25)],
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

  test('Confirmar feliz: va al repo con paciente y horario elegidos', () async {
    final repo = _RepoCreacion(reserva: _reservaFija());
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);
    final horario = _horarioTerapia();
    vm.elegirHorario(horario);

    final reserva = await vm.confirmarReserva();

    expect(reserva!.id, 'MS-C0DE0A50');
    expect(repo.llamadas, 1);
    expect(repo.pacienteIdRecibido, pacienteDemoId);
    expect(
      repo.horarioRecibido!.identica(horario),
      isTrue,
      reason: 'El horario elegido viaja EXACTO al repo (contrato §4.3).',
    );
    expect(vm.mensajeError, isNull);
    expect(vm.enviando, isFalse);
  });

  test('Doble envío protegido: mientras `enviando` el segundo envío no pasa',
      () async {
    final pendiente = Completer<ReservaPaciente>();
    final repo = _RepoCreacion(pendiente: pendiente);
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());

    final primerEnvio = vm.confirmarReserva();
    expect(vm.enviando, isTrue);

    final segundoEnvio = await vm.confirmarReserva();
    expect(segundoEnvio, isNull);
    expect(repo.llamadas, 1);

    pendiente.complete(_reservaFija());
    final reserva = await primerEnvio;
    expect(reserva!.id, 'MS-C0DE0A50');
    expect(vm.enviando, isFalse);
  });

  test('409: banner con mensajeDeBackend, horario limpio y fechas re-render',
      () async {
    final repo = _RepoCreacion(
      rechazo: const ErrorConflicto(
        'La hora seleccionada ya no está disponible para esa fecha.',
        409,
      ),
    );
    final disponibilidad = DisponibilidadContada(ahora: () => ahoraFija);
    final vm = modelo(repositorio: repo, disponibilidad: disponibilidad);
    await vm.cargar();
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);
    final llamadasAlElegir = disponibilidad.recargasDeFechas; // 1
    vm.elegirHorario(_horarioTerapia());

    final resultado = await vm.confirmarReserva();

    expect(resultado, isNull);
    expect(vm.mensajeError, 'La hora seleccionada ya no está disponible para esa fecha.');
    // Invalidación §5: la agenda se re-renderizó (2.ª recarga).
    expect(disponibilidad.recargasDeFechas, llamadasAlElegir + 1);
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
    final disponibilidad = DisponibilidadContada(ahora: () => ahoraFija);
    final vm = modelo(repositorio: repo, disponibilidad: disponibilidad);
    await vm.cargar();
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);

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
    expect(vm.mensajeError, 'El turno no está disponible para la fecha indicada.');
    expect(vm.horario, isNull);
    expect(disponibilidad.recargasDeFechas, 2);
    expect(vm.enviando, isFalse);
  });

  test('Elegir un horario borra el banner de error (mismo flujo del mock)',
      () async {
    final repo = _RepoCreacion(
      rechazo: const ErrorConflicto('La especialidad Psiquiatría requiere un pase médico previo otorgado por un profesional.', 409),
    );
    final vm = modelo(repositorio: repo);
    await vm.cargar();
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);
    vm.elegirHorario(_horarioTerapia());
    await vm.confirmarReserva();
    expect(vm.mensajeError, isNotNull);

    vm.elegirHorario(_horarioTerapia(hora: '09:15', numero: 2));

    expect(vm.mensajeError, isNull);
    expect(vm.horario!.hora, '09:15');
  });

  // ─── Ocupación VIVA compartida (revisión F1) ─────────────────────────────

  test('F1 · tras el alta, el slot reservado YA NO se ofrece en el re-render',
      () async {
    final repo = ReservaRepoMock(ahora: () => ahoraFija, generarCodigo: () => 'C0DE0A50');
    final disponibilidad = DisponibilidadDemo(
      ahora: () => ahoraFija,
      // Wiring del app (rutas_roles): la agenda LEe el estado del mock.
      ocupadasViva: () => repo.reservasActuales,
    );
    final vm = modelo(repositorio: repo, disponibilidad: disponibilidad);
    await vm.cargar();
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);
    final slotLibre = vm.dias
        .byFecha(DateTime(2026, 11, 18))
        .grupos
        .single
        .horarios
        .firstWhere((slot) => slot.numero == 1);

    // Alta feliz por el MOCK compartido (como lo hace el wizard).
    final reserva = await repo.reservarHorario(
      pacienteId: pacienteDemoId,
      horario: slotLibre,
    );
    expect(reserva.id, 'MS-C0DE0A50');

    // Re-render (el VM re-consulta `diasDeMedico`): la franja 09:00 ya no
    // está y el total del día baja a 11.
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);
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
    final repo = ReservaRepoMock(ahora: () => ahoraFija, generarCodigo: () => 'C0DE0A50');
    final disponibilidad = DisponibilidadDemo(
      ahora: () => ahoraFija,
      ocupadasViva: () => repo.reservasActuales,
    );
    final vm = modelo(repositorio: repo, disponibilidad: disponibilidad);
    await vm.cargar();
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);

    // OTRO paciente ocupa la franja con el mock compartido (el hueco que
    // provocaría el 409 de hora ocupada en la recorrida): el re-render
    // refleja el estado post-conflicto.
    await repo.reservarHorario(
      pacienteId: 'pac-02',
      horario: HorarioDisponible(
        turnoId: 'turno-1',
        fecha: DateTime(2026, 11, 18),
        hora: '10:15',
        numero: 6,
      ),
    );
    vm.elegirEspecialidad('Terapia');
    vm.elegirMedico(vm.medicos.first);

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

extension on List<DiaAgenda> {
  /// Día de la agenda con la fecha dada (con la fecha a medianoche).
  DiaAgenda byFecha(DateTime fecha) => firstWhere(
    (dia) =>
        dia.fecha.year == fecha.year &&
        dia.fecha.month == fecha.month &&
        dia.fecha.day == fecha.day,
  );
}

extension on HorarioDisponible {
  /// Igualdad de slot del wizard (turno + fecha + número).
  bool identica(HorarioDisponible otra) =>
      turnoId == otra.turnoId &&
      fecha.year == otra.fecha.year &&
      fecha.month == otra.fecha.month &&
      fecha.day == otra.fecha.day &&
      hora == otra.hora &&
      numero == otra.numero;
}
