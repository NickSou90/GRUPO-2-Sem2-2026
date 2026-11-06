import '../../domain/models/reserva_por_mes.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

abstract interface class EstadisticasRepository {
  Future<List<ReservaPorMes>> reservasPorPeriodo({
    required DateTime desde,
    required DateTime hasta,
  });
}

class EstadisticasRepositoryHttp implements EstadisticasRepository {
  const EstadisticasRepositoryHttp(this._api);

  static const _anioMinimo = 2000;
  static const _anioMaximo = 2100;

  final ApiClient _api;

  @override
  Future<List<ReservaPorMes>> reservasPorPeriodo({
    required DateTime desde,
    required DateTime hasta,
  }) async {
    final inicio = DateTime(desde.year, desde.month);
    final fin = DateTime(hasta.year, hasta.month);
    if (desde.year < _anioMinimo ||
        hasta.year > _anioMaximo ||
        inicio.isAfter(fin)) {
      throw const FormatException(
        'El período debe ser válido y estar entre los años 2000 y 2100.',
      );
    }

    final resultados = <ReservaPorMes>[];
    for (var anio = desde.year; anio <= hasta.year; anio++) {
      final respuesta = await _api.getList(
        '/api/estadisticas/reservas-por-mes',
        query: {'anio': '$anio'},
      );
      final porMes = <int, ReservaPorMes>{};
      for (final elemento in respuesta) {
        if (elemento is! Map) {
          throw const FormatException(
            'El servidor devolvió una estadística mensual inválida.',
          );
        }
        final reserva = ReservaPorMes.fromJson(
          Map<String, Object?>.from(elemento),
          anio: anio,
        );
        if (porMes.containsKey(reserva.mes)) {
          throw const FormatException(
            'El servidor devolvió meses duplicados en las estadísticas.',
          );
        }
        porMes[reserva.mes] = reserva;
      }

      if (porMes.length != 12) {
        throw const FormatException(
          'El servidor no devolvió los doce meses de las estadísticas.',
        );
      }

      for (var mes = 1; mes <= 12; mes++) {
        final fechaMes = DateTime(anio, mes);
        if (!fechaMes.isBefore(inicio) && !fechaMes.isAfter(fin)) {
          resultados.add(porMes[mes]!);
        }
      }
    }
    return List.unmodifiable(resultados);
  }
}

/// Usa el JWT de la sesión actual; no se incluyen tokens fijos en la app.
EstadisticasRepository crearEstadisticasRepository({SesionActual? sesion}) =>
    EstadisticasRepositoryHttp(
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
    );
