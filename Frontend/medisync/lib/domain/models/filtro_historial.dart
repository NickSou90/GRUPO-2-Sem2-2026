// Filtros RF-10 del historial de reservas del paciente (plan Móvil 5 §5.2:
// contrato congelado compartido por mock, HTTP y la web futura — §8.2).
//
// El tipo es un RECORD (`typedef FiltroHistorialReservas`): inmutable,
// estructural y sin jerarquía de clases — la barra de filtros de la hoja
// «Pasadas» lo compone y los repos lo consumen tal cual. El rango
// `desde/hasta` es INCLUSIVO sobre la FECHA de la reserva (parte-date;
// la hora de la franja NO filtra): mapea 1:1 con los `LocalDate` del
// backend (`GET /api/reservas?desde=&hasta=`, §5.1).

/// Orden del historial RF-10. El transporte SIEMPRE viaja UPPERCASE
/// (determinista); `null` en el filtro ⇒ sin parámetro `orden` en la query
/// ⇒ el default del backend («recientes primero», DESC).
enum OrdenHistorial { ascendente, descendente }

extension OrdenHistorialTransporte on OrdenHistorial {
  /// Query `orden` del backend (F1: case-insensitive; enviamos UPPERCASE).
  String get transporte => this == OrdenHistorial.ascendente ? 'ASC' : 'DESC';
}

/// Filtros RF-10 — `desde`/`hasta` INCLUSIVOS sobre la FECHA de la reserva
/// (comparación por parte-date; la hora de la franja NO filtra).
typedef FiltroHistorialReservas = ({
  int? especialidadId,
  DateTime? desde,
  DateTime? hasta,
  OrdenHistorial? orden,
});

/// `true` cuando hay ALGÚN parámetro seteado (regla de la hoja §6 M2:
/// sin filtros ⇒ semilla del portal, cero HTTP).
bool filtroHistorialActivo(FiltroHistorialReservas? filtros) {
  if (filtros == null) return false;
  return filtros.especialidadId != null ||
      filtros.desde != null ||
      filtros.hasta != null ||
      filtros.orden != null;
}
