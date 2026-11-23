/// Estadísticas en porcentaje del administrador (gráficos de torta).
library;

int _conteo(Map<String, Object?> json, String clave) {
  final valor = json[clave];
  if (valor is! num || valor < 0 || valor != valor.toInt()) {
    throw FormatException(
      'La respuesta del servidor contiene un valor inválido en «$clave».',
    );
  }
  return valor.toInt();
}

/// Porcentaje de [parte] sobre [total] (0 si no hay total).
double porcentaje(int parte, int total) => total <= 0 ? 0 : parte * 100 / total;

/// Reservas del período (todos los estados) y cuántas están canceladas.
class ReservasCanceladas {
  const ReservasCanceladas({
    required this.totalReservas,
    required this.canceladas,
  });

  final int totalReservas;
  final int canceladas;

  int get noCanceladas => totalReservas - canceladas;

  factory ReservasCanceladas.fromJson(Map<String, Object?> json) {
    final total = _conteo(json, 'totalReservas');
    final canceladas = _conteo(json, 'canceladas');
    if (canceladas > total) {
      throw const FormatException(
        'El servidor devolvió más reservas canceladas que reservas.',
      );
    }
    return ReservasCanceladas(totalReservas: total, canceladas: canceladas);
  }
}

/// Cupos que ofrecieron los turnos en el período y cuántos se reservaron.
class OcupacionCupos {
  const OcupacionCupos({
    required this.cuposOfrecidos,
    required this.cuposReservados,
  });

  final int cuposOfrecidos;
  final int cuposReservados;

  int get cuposLibres => cuposOfrecidos - cuposReservados;

  factory OcupacionCupos.fromJson(Map<String, Object?> json) {
    final ofrecidos = _conteo(json, 'cuposOfrecidos');
    final reservados = _conteo(json, 'cuposReservados');
    if (reservados > ofrecidos) {
      throw const FormatException(
        'El servidor devolvió más cupos reservados que ofrecidos.',
      );
    }
    return OcupacionCupos(
      cuposOfrecidos: ofrecidos,
      cuposReservados: reservados,
    );
  }
}

/// Todos los pacientes según el canal desde el que iniciaron sesión.
class UsoCanales {
  const UsoCanales({
    required this.totalPacientes,
    required this.soloWeb,
    required this.soloMovil,
    required this.ambas,
    required this.ninguna,
  });

  final int totalPacientes;
  final int soloWeb;
  final int soloMovil;
  final int ambas;
  final int ninguna;

  factory UsoCanales.fromJson(Map<String, Object?> json) {
    final uso = UsoCanales(
      totalPacientes: _conteo(json, 'totalPacientes'),
      soloWeb: _conteo(json, 'soloWeb'),
      soloMovil: _conteo(json, 'soloMovil'),
      ambas: _conteo(json, 'ambas'),
      ninguna: _conteo(json, 'ninguna'),
    );
    if (uso.soloWeb + uso.soloMovil + uso.ambas + uso.ninguna !=
        uso.totalPacientes) {
      throw const FormatException(
        'Las categorías de uso de canales no suman el total de pacientes.',
      );
    }
    return uso;
  }
}
