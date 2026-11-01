import '../../domain/models/reserva_paciente.dart';
import 'datos_demo_paciente.dart';
import 'reserva_repo.dart';

/// Implementación DEMO de `ReservaRepo` (plan móvil 0 §5.5): solo lectura,
/// sin red; devuelve las semillas de `datos_demo_paciente.dart`, con las
/// fechas relativas al "hoy" de la función de reloj inyectable para que las
/// demos siempre traigan consultas futuras (los tests fijan el reloj).
///
/// No conoce servicios HTTP: en la fase de conexión se sustituye por el
/// repo HTTP en el único punto de swap (§5.6). Constructor acepta
/// [semillas] para que los tests inyecten reservas propias (pasadas,
/// otras fechas) y prueben el filtro de futuras y el orden.
class ReservaRepoMock implements ReservaRepo {
  const ReservaRepoMock({
    DateTime Function()? ahora,
    List<ReservaPaciente>? semillas,
  }) : _ahora = ahora ?? DateTime.now,
       _reservas = semillas;

  /// Reloj del mock (los seeds se construyen relativos a este "hoy").
  final DateTime Function() _ahora;

  final List<ReservaPaciente>? _reservas;

  @override
  Future<List<ReservaPaciente>> obtenerReservasPaciente(
    String pacienteId,
  ) async {
    final ahora = _ahora();
    final semillas = _reservas ?? reservasDemoPaciente(ahora: () => ahora);
    final futuras =
        semillas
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
}
