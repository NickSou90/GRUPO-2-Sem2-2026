import 'package:medisync/domain/models/turno.dart';
import 'package:medisync/domain/models/disponibilidad.dart';
import 'package:medisync/domain/models/reserva.dart';
import 'package:medisync/data/services/api_error.dart';

// El catálogo (CatalogoReserva/Referencia*) llega por el export de compat de
// `datos_demo_reserva.dart` (§M1); este import es el mismo que trae la semilla.
import 'datos_demo_reserva.dart';

import 'package:medisync/data/repositories/reserva_repo.dart';

/// Fuente de datos DEMO del CU 2.2 (fase visual): replica `obtenerHorariosReservables`
/// y `reservarOrdenTurno` de `turnos.js` + `tienePaseVigente` de `pases.js`,
/// lanzando los errores tipados como los clasificaría el `ApiClient` con los
/// mensajes EXACTOS del contrato (`BRIEF_F3_Frontend_CU2.2.md` §Shapes).
///
/// La fase de lógica agrega `ReservaRepoHttp implements ReservaRepo` sin
/// modificar esta clase ni la interface: las vistas/VMs solo conocen la
/// interface (plan §4.3 — el punto de swap es el default del constructor de
/// la vista, `ReservaRepoMock()` → `ReservaRepoHttp(...)`).
///
/// Regla de la demo: la agenda visible replica la presentación del mock-up;
/// la validación fina del POST es la del backend (mural 409/404). Por eso el
/// `confirmarReserva` demo REVALIDA la grilla de la hora (400, detail EXACTO
/// del brief), el corte RN-06, el cupo y el duplicado aunque el slot se
/// viera libre — mismo rol que el POST real. Sin validación espejo adicional
/// (la agenda demo quita los slots ocupados: «hora ya ocupada» no puede
/// ocurrir).
class ReservaRepoMock implements ReservaRepo {
  /// [ahora] reloj inyectable (imprescindible para tests con «hoy» fijo).
  /// [datos] semilla inyectable para variantes de test (pases, suspensiones);
  /// el default es el seed demo de `datos_demo_reserva.dart`.
  ReservaRepoMock({DateTime Function()? ahora, DatosDemoReserva? datos})
    : _ahora = ahora ?? DateTime.now,
      _datos = datos ?? DatosDemoReserva.demo(ahora: ahora ?? DateTime.now) {
    _reservas = List<ReservaDemo>.of(_datos.reservasDemo);
    _siguienteId = _datos.idPrimeraReservaNueva;
  }

  final DateTime Function() _ahora;
  final DatosDemoReserva _datos;

  late final List<ReservaDemo> _reservas;
  late int _siguienteId;

  static const _margenVentanilla = Duration(minutes: 15); // RN-06

  @override
  Future<CatalogoReserva> cargarCatalogo() async => _datos.catalogo;

  @override
  Future<List<TurnoReservable>> listarTurnosHabilitados() async => [
    for (final turno in _datos.turnos)
      if (turno.estado == EstadoTurno.HABILITADO) turno,
  ];

  @override
  Future<DatosPacienteReserva?> datosDelPaciente() async {
    return _datos.paciente;
  }

  // ---------------------------------------------------------------------------
  // Horarios reservables — port de `obtenerHorariosReservables` (turnos.js)
  // ---------------------------------------------------------------------------

  @override
  Future<List<DiaDisponible>> horariosDeTurno(TurnoReservable turno) async {
    final ahora = _ahora();
    final hoy = _soloFecha(ahora);
    final limite = ahora.add(_margenVentanilla);
    final inicioMinutos = _minutosDe(turno.horaInicio);
    final finMinutos = _minutosDe(turno.horaFin);
    final capacidad = turno.capacidadMaxima;
    final desde = _datos.suspensiones[turno.id];

    final dias = <DiaDisponible>[];
    for (var i = 0; i < 28; i++) {
      // Horizonte de 28 días (plan §6.2) desde hoy.
      final fecha = hoy.add(Duration(days: i));
      if (fecha.weekday != _diaDe(turno.diaSemana)) continue;
      // Suspensión demo: fechas iguales o posteriores a `desde` descartadas.
      if (desde != null && !fecha.isBefore(desde)) continue;

      final enFecha = _reservasEn(turno.id, fecha);
      final numerosOcupados = {for (final r in enFecha) r.numero};
      final horasOcupadas = {for (final r in enFecha) r.hora};

      // Franja n: minuto de inicio = inicio + floor(n*(fin-inicio)/capacidad)
      // (turnos.js); cada franja lleva su número 1..capacidadMaxima.
      final horarios = <HorarioDisponible>[];
      if (capacidad != null && capacidad > 0 && finMinutos > inicioMinutos) {
        for (var n = 0; n < capacidad; n++) {
          final minuto =
              inicioMinutos + (n * (finMinutos - inicioMinutos)) ~/ capacidad;
          final hora = _horaDe(minuto);
          final franja = DateTime(
            fecha.year,
            fecha.month,
            fecha.day,
            minuto ~/ 60,
            minuto % 60,
          );
          // RN-06: franjas pasadas y las de hoy a menos de 15 minutos.
          if (franja.isBefore(limite)) continue;
          final numero = n + 1;
          // Ocupadas removidas (turnos.js: por numero o por fecha-hora).
          if (numerosOcupados.contains(numero) ||
              horasOcupadas.contains(hora)) {
            continue;
          }
          horarios.add(
            HorarioDisponible(
              turnoId: turno.id,
              fecha: fecha,
              hora: hora,
              numero: numero,
            ),
          );
        }
      }
      if (horarios.isEmpty) continue; // La fecha no se lista sin franjas.
      dias.add(
        DiaDisponible(
          fecha: fecha,
          grupos: [
            GrupoHorarios(
              consultorio: turno.nombreConsultorio,
              consultorioId: turno.consultorioId,
              horarios: horarios,
            ),
          ],
          total: horarios.length,
        ),
      );
    }
    return dias;
  }

  // ---------------------------------------------------------------------------
  // Confirmación — pasos del CU sobre la demo (plan §6.3)
  // ---------------------------------------------------------------------------

  @override
  Future<Reserva> confirmarReserva({
    required int turnoId,
    required DateTime fecha,
    required String hora,
  }) async {
    final ahora = _ahora();
    final hoy = _soloFecha(ahora);
    final f = _soloFecha(fecha);

    final turno = _turnoDe(turnoId);
    // 1) Turno inexistente o fecha no aplicable → 404 con el mensaje EXACTO
    //    del contrato.
    if (turno == null ||
        f.isBefore(hoy) ||
        f.weekday != _diaDe(turno.diaSemana)) {
      throw const ErrorNoEncontrado(
        'El turno no está disponible para la fecha indicada.',
        404,
      );
    }

    final desde = _datos.suspensiones[turno.id];
    if (desde != null && !f.isBefore(desde)) {
      // Fecha suspendida → 404 (TurnoInexistenteException del backend).
      throw const ErrorNoEncontrado(
        'El turno no está disponible para la fecha indicada.',
        404,
      );
    }

    // 2) La hora elegida DEBE caer en la grilla de franjas del turno (D-2:
    //    franjas equidistantes entre horaInicio y horaFin, excluye el fin).
    //    Fuera de la grilla → 400 con el detail EXACTO del brief. Acepta
    //    ambos formatos ('HH:mm' y 'HH:mm:ss' con segundos :00, D-5).
    final horaElegida = _horaDe(_minutosDe(hora)); // normalizada a 'HH:mm'
    if (!_grillaDeTurno(turno).contains(horaElegida)) {
      throw const ErrorDatosInvalidos(
        'La hora indicada no corresponde a la grilla del turno.',
        400,
      );
    }

    final enFecha = _reservasEn(turno.id, f);
    final capacidad = turno.capacidadMaxima;
    final numero = enFecha.length + 1; // correlativo turno+fecha (D-5: el
    // backend asigna el numeroEnTurno; la hora NO la impone el turno).

    // Corte RN-06 de HOY: la franja de la hora ELEGIDA a menos de 15 minutos
    // ya no da tiempo de ventanilla → 404 con su mensaje EXACTO. (Con D-5 el
    // paciente elige la hora; la franja correlativa perdió sentido.)
    if (f.isAtSameMomentAs(hoy)) {
      final horaLimite = ahora.add(_margenVentanilla);
      final franja = DateTime(
        f.year,
        f.month,
        f.day,
        _minutosDe(horaElegida) ~/ 60,
        _minutosDe(horaElegida) % 60,
      );
      if (franja.isBefore(horaLimite)) {
        throw const ErrorNoEncontrado(
          'El turno de hoy ya no admite reservas: no queda tiempo para '
          'presentarse en ventanilla.',
          404,
        );
      }
    }

    // 2) Especialidad con requierePase sin pase demo vigente → 409 EXACTO.
    final especialidad = _especialidadDe(turno.especialidadId);
    if (especialidad != null && especialidad.requierePase) {
      final tienePase = tienePaseTipado(
        _datos.pases,
        pacienteId: _datos.idPaciente,
        especialidad: especialidad.nombre,
        ahora: ahora,
      );
      if (!tienePase) {
        throw const ErrorConflicto(
          'La especialidad requiere un pase habilitado y vigente.',
          409,
        );
      }
    }

    // 3) Duplicado paciente/turno/fecha → 409 EXACTO (una reserva activa
    //    del paciente demo por turno+fecha).
    if (enFecha.any((r) => r.pacienteId == _datos.idPaciente)) {
      throw const ErrorConflicto(
        'Ya tiene una reserva para ese turno en esa fecha.',
        409,
      );
    }

    // 4) Sin cupo en ese turno+fecha → 409 EXACTO (revalidación del POST,
    //    aunque el slot se viera «libre» en la agenda demo).
    if (capacidad != null && capacidad > 0 && enFecha.length >= capacidad) {
      throw const ErrorConflicto(
        'El turno no tiene cupos disponibles para esa fecha.',
        409,
      );
    }

    // 5) Éxito: agrega la reserva demo (id autoincremental) con la hora
    //    ELEGIDA por el paciente (D-5 — antes viajaba la franja correlativa)
    //    y devuelve el `Reserva` del 201 (el ViewModel navega con ella).
    final reserva = ReservaDemo(
      id: _siguienteId++,
      turnoId: turno.id,
      pacienteId: _datos.idPaciente,
      fecha: f,
      hora: horaElegida,
      numero: numero,
    );
    _reservas.add(reserva);
    return Reserva(
      id: reserva.id,
      turnoId: reserva.turnoId,
      fecha: reserva.fecha,
      numeroEnTurno: reserva.numero,
      estado: EstadoReserva.RESERVADO,
      medicoId: turno.medicoId,
      especialidadId: turno.especialidadId,
      pacienteId: reserva.pacienteId,
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  TurnoReservable? _turnoDe(int id) {
    for (final turno in _datos.turnos) {
      if (turno.id == id) return turno;
    }
    return null;
  }

  ReferenciaEspecialidad? _especialidadDe(int? id) {
    if (id == null) return null;
    for (final especialidad in _datos.especialidades) {
      if (especialidad.id == id) return especialidad;
    }
    return null;
  }

  List<ReservaDemo> _reservasEn(int turnoId, DateTime fecha) => [
    for (final reserva in _reservas)
      if (reserva.turnoId == turnoId && _soloFecha(reserva.fecha) == fecha)
        reserva,
  ];

  /// Grilla de horas 'HH:mm' de las franjas del turno (D-2): franjas
  /// equidistantes en cantidad `capacidadMaxima` entre horaInicio y horaFin
  /// (excluye el fin) — el mismo cálculo de la agenda.
  static List<String> _grillaDeTurno(TurnoReservable turno) {
    final inicioMinutos = _minutosDe(turno.horaInicio);
    final finMinutos = _minutosDe(turno.horaFin);
    final capacidad = turno.capacidadMaxima;
    if (capacidad == null || capacidad <= 0 || finMinutos <= inicioMinutos) {
      return [turno.horaInicioCorta];
    }
    return [
      for (var n = 0; n < capacidad; n++)
        _horaDe(
          inicioMinutos + (n * (finMinutos - inicioMinutos)) ~/ capacidad,
        ),
    ];
  }

  static int _minutosDe(String hora) {
    final partes = hora.split(':');
    return int.parse(partes[0]) * 60 + int.parse(partes[1]);
  }

  static String _horaDe(int minuto) =>
      '${_dosDigitos(minuto ~/ 60)}:${_dosDigitos(minuto % 60)}';

  static String _dosDigitos(int valor) => valor.toString().padLeft(2, '0');

  static DateTime _soloFecha(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);

  /// Dart weekday: LUNES=1 … DOMINGO=7 — coincide con DiaSemana.index + 1.
  static int _diaDe(DiaSemana dia) => dia.index + 1;
}
