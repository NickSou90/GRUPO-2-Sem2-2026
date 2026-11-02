// Modelos de disponibilidad del CU 2.2 (móvil). Port de la interface
// CONGELADA del plan web (plan-cu2.2-reservar-orden-front-fase-visual,
// domain/models/disponibilidad.dart), con UNA divergencia móvil: los ids del
// repo móvil son `String` con el formato del mockup (`turno-1`, `MS-74921`;
// ver ReservaPaciente), no `int` como el `TurnoDTO` HTTP. La fase de conexión
// adaptará ese id en el repo HTTP (una línea por vista, como fija el plan).
// El resto de los modelos (`TurnoReservable`, `DiaDisponible`…) se agrega en
// el milestone del wizard SIN cambiar este archivo ya usado por el repo.

/// Un horario concreto reservable (o elegido) del mock-up V2.
class HorarioDisponible {
  const HorarioDisponible({
    required this.turnoId,
    required this.fecha,
    required this.hora,
    required this.numero,
  });

  /// Turno del que proviene el horario («turno-1» en el modo demo).
  final String turnoId;

  /// Día de la consulta (medianoche local de esa fecha; en transporte
  /// HTTP será `yyyy-MM-dd`).
  final DateTime fecha;

  /// Hora de la franja, «HH:mm» (formato de presentación del mock-up).
  final String hora;

  /// Número de orden dentro del turno (1..maxNumeros, numeración del mock).
  final int numero;

  /// Fecha y hora completas de la franja (lo que viaja como `fechaISO` del
  /// horario elegido en `turnos.js`).
  DateTime get fechaHora {
    final partes = hora.split(':');
    final h = int.tryParse(partes.first) ?? 0;
    final m = partes.length > 1 ? (int.tryParse(partes[1]) ?? 0) : 0;
    return DateTime(fecha.year, fecha.month, fecha.day, h, m);
  }
}
