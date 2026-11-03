class ReservaPorMes {
  const ReservaPorMes({
    required this.anio,
    required this.mes,
    required this.cantidadReservas,
  });

  final int anio;
  final int mes;
  final int cantidadReservas;

  factory ReservaPorMes.fromJson(
    Map<String, Object?> json, {
    required int anio,
  }) {
    final mes = json['mes'];
    final cantidad = json['cantidadReservas'];
    if (mes is! num ||
        cantidad is! num ||
        mes.toInt() < 1 ||
        mes.toInt() > 12 ||
        mes != mes.toInt() ||
        cantidad < 0 ||
        cantidad != cantidad.toInt()) {
      throw const FormatException(
        'La respuesta del servidor contiene una estadística mensual inválida.',
      );
    }
    return ReservaPorMes(
      anio: anio,
      mes: mes.toInt(),
      cantidadReservas: cantidad.toInt(),
    );
  }
}
