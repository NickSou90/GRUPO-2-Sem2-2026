import '../../domain/models/reserva_paciente.dart';

/// Fuente de datos del paciente para el portal y su agenda (plan móvil 0
/// §5.5). Interface CONGELADA: en la fase de conexión se implementa con HTTP
/// (`ReservaRepoHttp`) SIN cambiar la firma de los métodos ya congelados, de
/// modo que vistas, ViewModels y tests no cambian.
abstract interface class ReservaRepo {
  /// Reservas confirmadas en el futuro del paciente actual, asc por fecha.
  Future<List<ReservaPaciente>> obtenerReservasPaciente(String pacienteId);

  // El método de creación (reservar + errores 409/404) lo agrega el PLAN 2
  // SIN cambiar la firma de los métodos ya congelados: la vista no cambia.
}
