import '../../domain/models/disponibilidad.dart';
import '../../domain/models/reserva_paciente.dart';

/// Fuente de datos del paciente para el portal y su agenda (plan móvil 0
/// §5.5) y para la reserva de orden (plan móvil 2 §4.3). Interface CONGELADA:
/// en la fase de conexión se implementa con HTTP (`ReservaRepoHttp`) SIN
/// cambiar la firma de los métodos ya congelados, de modo que vistas,
/// ViewModels y tests no cambian.
abstract interface class ReservaRepo {
  /// Reservas confirmadas en el futuro del paciente actual, asc por fecha.
  Future<List<ReservaPaciente>> obtenerReservasPaciente(String pacienteId);

  /// Confirma la reserva del horario elegido (plan móvil 2 §4.3 — firma
  /// mínima de creación; método de lectura y nombres del plan 0 no cambian).
  /// Equivalentes a `reservarOrdenTurno` de `turnos.js`: el mock valida el
  /// horario, el pase y el duplicado con la lógica demo y el repo HTTP
  /// propagará los mismos errores clasificados por `ApiClient`, con el
  /// `mensajeDeBackend` para la UI (RNF-09). Errores: `ErrorConflicto`
  /// (409: cupo/hora ocupada, duplicado, pase requerido), `ErrorNoEncontrado`
  /// (404: turno/horario inexistente o no disponible).
  Future<ReservaPaciente> reservarHorario({
    required String pacienteId,
    required HorarioDisponible horario,
  });
}
