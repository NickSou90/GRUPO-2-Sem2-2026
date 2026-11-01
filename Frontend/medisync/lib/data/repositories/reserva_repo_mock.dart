import '../../domain/models/disponibilidad.dart';
import '../../domain/models/reserva_paciente.dart';
import '../../domain/models/turno.dart' show DiaSemana;
import '../services/api_error.dart';
import 'datos_demo_paciente.dart';
import 'datos_demo_turnos.dart';
import 'reserva_repo.dart';

/// Generador del código de id (`MS-XXXXXXXX`, 8 hex) — replica el
/// `crypto.randomUUID().slice(0, 8).toUpperCase()` de `turnos.js
/// · reservarOrdenTurno`. Función top-level para que sea tear-off constante
/// (valor por defecto del parámetro del mock).
String _generarCodigoAleatorio() {
  const caracteres = '0123456789ABCDEF';
  final posicion = DateTime.now().microsecondsSinceEpoch;
  // Pseudoaleatoriedad suficiente para una demo (los tests inyectan un
  // generador fijo): mezcla el reloj para no repetir códigos en la corrida.
  var semilla = posicion;
  String codigo() {
    semilla = (semilla * 1103515245 + 12345) % 2147483647;
    return caracteres[semilla % 16];
  }

  return '${codigo()}${codigo()}${codigo()}${codigo()}'
      '${codigo()}${codigo()}${codigo()}${codigo()}';
}

/// Implementación DEMO de `ReservaRepo`: portal (plan móvil 0 §5.5) + reserva
/// de orden (plan móvil 2, milestone M1). Sin red; los modelos de dominio son
/// del mockup y la lógica replica los scripts demo:
///   · `turnos.js · reservarOrdenTurno`: validaciones del POST demo
///     (pase → duplicado → disponibilidad), alta con id `MS-XXXXXXXX`
///     y número de orden dentro del turno, y persistencia en memoria del
///     estado demo (lo reservado aparece en «Mis reservas» del portal).
///   · `turnos.js · obtenerHorariosReservables`: grilla del turno partida en
///     `maxNumeros` franjas entre horaInicio y horaFin (excluye horaFin),
///     fechas del día del turno dentro del horizonte de 28 días y fuera de
///     suspensiones, horas pasadas excluidas, ocupación por reservas.
///   · `pases.js · tienePaseVigente` (en `datos_demo_turnos.dart`).
/// Los errores se lanzan TIPADOS (`ApiError`) con la clasificación que haría
/// el `ApiClient` contra el contrato del CU 2.2 (409 conflictos, 404 no
/// encontrado); el mock no silencia errores, los propaga como el HTTP.
///
/// El [semillas]/[turnos]/[pases]/[generarCodigo] inyectables permiten a los
/// tests fijar variantes sin tocar la demo. En la fase de conexión el mock se
/// sustituye por `ReservaRepoHttp` en el único punto de swap (§ plan 0 §5.6).
class ReservaRepoMock implements ReservaRepo {
  ReservaRepoMock({
    DateTime Function()? ahora,
    List<ReservaPaciente>? semillas,
    List<TurnoDemo>? turnos,
    List<PaseDemo>? pases,
    String Function()? generarCodigo,
  }) : _ahora = ahora ?? DateTime.now,
       _turnos = turnos ?? turnosDemo,
       _pases = pases ?? pasesDemo,
       _generarCodigo = generarCodigo ?? _generarCodigoAleatorio {
    // El estado DEMO nace de las semillas: reservas del portal (implícitas
    // con `reservasDemoPaciente`) o las inyectadas por los tests. Lo que se
    // confirma queda en ESTE estado (persistencia en memoria, sin red).
    final reloj = _ahora;
    _reservas = List.of(semillas ?? reservasDemoPaciente(ahora: () => reloj()));
  }

  /// Horizonte de lanzamiento de la agenda demo (28 días), `turnos.js`.
  static const _horizonteDias = 28;

  /// Reloj del mock (los seeds se construyen relativos a este "hoy").
  final DateTime Function() _ahora;

  /// Semillas de lectura (recibidas o demo) aisladas por instancia.
  final List<TurnoDemo> _turnos;
  final List<PaseDemo> _pases;
  final String Function() _generarCodigo;

  /// Estado demo en memoria: reservas del paciente (semillas + altas).
  late final List<ReservaPaciente> _reservas;

  // -- Lectura (plan móvil 0, contrato sin cambios) --------------------------

  @override
  Future<List<ReservaPaciente>> obtenerReservasPaciente(
    String pacienteId,
  ) async {
    final ahora = _ahora();
    final futuras =
        _reservas
            .where(
              (reserva) =>
                  reserva.pacienteId == pacienteId &&
                  reserva.estado == EstadoReservaPaciente.confirmada &&
                  reserva.fecha.isAfter(ahora),
            )
            .toList()
          ..sort((a, b) => a.fecha.compareTo(b.fecha));
    return List.unmodifiable(futuras);
  }

  // -- Creación (plan móvil 2, M1 · `reservarOrdenTurno`) --------------------

  @override
  Future<ReservaPaciente> reservarHorario({
    required String pacienteId,
    required HorarioDisponible horario,
  }) async {
    final ahora = _ahora();
    final fecha = _soloFecha(horario.fecha);
    final turno = _turnoDe(horario.turnoId);

    // 1) Turno/horario no aplicable (inexistente, fecha ajena al turno,
    //    pasada, suspendida o fuera del horizonte) → 404 con el mensaje del
    //    contrato (`TurnoInexistenteException` del backend).
    if (turno == null ||
        fecha.isBefore(_soloFecha(ahora)) ||
        fecha.isAfter(_soloFecha(ahora).add(const Duration(days: _horizonteDias - 1))) ||
        fecha.weekday != _diaDe(turno.diaSemana) ||
        !turnoDisponibleEnFecha(turno.suspension, fecha)) {
      throw const ErrorNoEncontrado(
        'El turno no está disponible para la fecha indicada.',
        404,
      );
    }

    // 2) Pase habilitante (RN: `pases.js · tienePaseVigente`, mensaje del
    //    mockup `turnos.js · reservarOrdenTurno`) → 409.
    if (especialidadRequierePase(turno.especialidad) &&
        !tienePaseVigente(
          _pases,
          pacienteId: pacienteId,
          especialidad: turno.especialidad,
          ahora: ahora,
        )) {
      throw ErrorConflicto(
        'La especialidad ${turno.especialidad} requiere un pase médico '
        'previo otorgado por un profesional. No posees un pase vigente '
        'para esta especialidad.',
        409,
      );
    }

    // 3) Duplicado del paciente para el mismo turno+fecha → 409 con el
    //    mensaje EXACTO del contrato (`ReservaNoPermitidaException`).
    final yaReservada = _reservas.any(
      (reserva) =>
          reserva.pacienteId == pacienteId &&
          reserva.turnoId == turno.id &&
          reserva.estado == EstadoReservaPaciente.confirmada &&
          _soloFecha(reserva.fecha) == fecha,
    );
    if (yaReservada) {
      throw const ErrorConflicto(
        'Ya tiene una reserva para ese turno en esa fecha.',
        409,
      );
    }

    // 4) Disponibilidad del slot (`obtenerHorariosReservables` de
    //    `turnos.js`): grilla del día + franja futura + ocupación. Un slot
    //    inexistente o pasado → 404 («horario ya no disponible»); un slot
    //    de la grilla que ya quedó ocupado → 409 (`CapacidadTurnoAgotada`
    //    / hora ya ocupada del contrato).
    final franja = _franjaDe(turno, fecha, horario);
    if (franja == null || !franja.isAfter(ahora)) {
      throw const ErrorNoEncontrado(
        'El horario ya no está disponible. Selecciona otro horario.',
        404,
      );
    }
    final horaCompartida = _horasIguales(horario.hora, franja);
    final ocupado = _reservas.any(
      (reserva) =>
          reserva.turnoId == turno.id &&
          reserva.estado == EstadoReservaPaciente.confirmada &&
          _soloFecha(reserva.fecha) == fecha &&
          (reserva.numero == horario.numero ||
              (horaCompartida && reserva.fecha.isAtSameMomentAs(franja))),
    );
    if (ocupado) {
      throw const ErrorConflicto(
        'La hora seleccionada ya no está disponible para esa fecha.',
        409,
      );
    }

    // 5) Éxito: alta con id «MS-XXXXXXXX» y número de orden dentro del
    //    turno; queda en el estado demo (la lectura del portal la muestra).
    final reserva = ReservaPaciente(
      id: 'MS-${_generarCodigo()}',
      turnoId: turno.id,
      pacienteId: pacienteId,
      medico: turno.medico,
      especialidad: turno.especialidad,
      consultorio: turno.consultorio,
      fecha: franja,
      numero: horario.numero,
    );
    _reservas.add(reserva);
    return reserva;
  }

  // -- Helpers del port demo -------------------------------------------------

  TurnoDemo? _turnoDe(String id) {
    for (final turno in _turnos) {
      if (turno.id == id) return turno;
    }
    return null;
  }

  /// Franja completa (`DateTime` con hora) del horario elegido, si el
  /// horario corresponde a un slot REAL de la grilla del turno ese día:
  /// `minuto = inicio + floor(n * (fin - inicio) / maxNumeros)` para el
  /// número `n` (`obtenerHorariosReservables` de `turnos.js`); la hora del
  /// horario debe coincidir con la del slot. Devuelve null si el horario no
  /// es un slot de la grilla (número inválido, hora ajena a la franja o
  /// formato malformado).
  DateTime? _franjaDe(TurnoDemo turno, DateTime fecha, HorarioDisponible horario) {
    if (horario.numero < 1 || horario.numero > turno.maxNumeros) return null;
    final slot = _minutoDeFranja(turno, horario.numero);
    if (slot == null) return null;
    final partes = horario.hora.split(':');
    final hora = int.tryParse(partes.first);
    final minuto = partes.length > 1 ? int.tryParse(partes[1]) : null;
    if (hora == null || minuto == null || _horaDe(slot) != horario.hora.trim()) {
      return null;
    }
    return DateTime(fecha.year, fecha.month, fecha.day, slot ~/ 60, slot % 60);
  }

  /// Minuto de inicio del número [numero] dentro del turno (`turnos.js`),
  /// null si la franja no divide en números válidos.
  int? _minutoDeFranja(TurnoDemo turno, int numero) {
    final inicio = _minutosDe(turno.horaInicio);
    final fin = _minutosDe(turno.horaFin);
    if (turno.maxNumeros < 1 || fin <= inicio) return null;
    return inicio + ((numero - 1) * (fin - inicio)) ~/ turno.maxNumeros;
  }

  static int _minutosDe(String hora) {
    final partes = hora.split(':');
    return (int.tryParse(partes.first) ?? 0) * 60 +
        (partes.length > 1 ? (int.tryParse(partes[1]) ?? 0) : 0);
  }

  static String _horaDe(int minuto) =>
      '${_dosDigitos(minuto ~/ 60)}:${_dosDigitos(minuto % 60)}';

  static bool _horasIguales(String hora, DateTime franja) =>
      hora.trim() == _horaDe(franja.hour * 60 + franja.minute);

  static String _dosDigitos(int valor) => valor.toString().padLeft(2, '0');

  static DateTime _soloFecha(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);

  /// Dart weekday: LUNES=1 … DOMINGO=7 (coincide con `DiaSemana.index + 1`).
  static int _diaDe(DiaSemana dia) => dia.index + 1;
}
