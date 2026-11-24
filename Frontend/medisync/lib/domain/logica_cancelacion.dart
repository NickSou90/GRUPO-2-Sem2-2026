/// RF-09 — Evaluación de cancelabilidad para la UI (precheck de
/// presentación). Semántica CONGELADA, idéntica en la rama web y en la
/// móvil, espejo de la del backend (`ReservaService`,
/// `ANTELACION_CANCELACION = 48 h`): se muestra el botón activo si y solo
/// si `estado == RESERVADO` y faltan ≥ 48 h para el inicio de la consulta
/// (exactamente 48 h TAMBIÉN vale; si la fecha ya pasó, menos aún).
///
/// Copys congeladas RF-09 (las mismas en web y móvil; la de «fuera de
/// plazo» es el `detail` EXACTO del backend RFC 7807).
library;

import 'models/reserva.dart';

const String motivoCancelarFueraDePlazo =
    'Solo se puede cancelar con al menos 48 horas de antelación a la consulta.';
const String motivoCancelarYaCancelada = 'La reserva ya fue cancelada.';
const String motivoCancelarOrdenEmitida =
    'La orden ya fue emitida y no puede cancelarse.';
/// `detail` exacto del backend (ReservaNoCancelableException de una EXPIRADO).
const String motivoCancelarExpirada =
    'La reserva expiró por falta de presentación en término y no puede cancelarse.';
const String motivoCancelarConsultaPasada =
    'La consulta ya se realizó y no se puede cancelar.';

/// [ahora] reloj inyectable para los tests de integración.
({bool permitida, String motivo}) evaluarCancelacion(
  Reserva reserva, {
  DateTime? ahora,
}) {
  final instante = ahora ?? DateTime.now();
  if (reserva.estado == EstadoReserva.CANCELADO) {
    return (permitida: false, motivo: motivoCancelarYaCancelada);
  }
  if (reserva.estado == EstadoReserva.EMITIDO) {
    return (permitida: false, motivo: motivoCancelarOrdenEmitida);
  }
  if (reserva.estado == EstadoReserva.EXPIRADO) {
    return (permitida: false, motivo: motivoCancelarExpirada);
  }
  final antelacion = reserva.fecha.difference(instante);
  if (antelacion.isNegative) {
    return (permitida: false, motivo: motivoCancelarConsultaPasada);
  }
  if (antelacion < const Duration(hours: 48)) {
    return (permitida: false, motivo: motivoCancelarFueraDePlazo);
  }
  return (permitida: true, motivo: '');
}
