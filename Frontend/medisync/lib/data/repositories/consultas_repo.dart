import '../../domain/models/consulta_clinica.dart';

/// Fuente de datos de la Historia Clínica del paciente (RF-12/RF-13, plan
/// móvil 3 §4.1/§5). Interface CONGELADA: en la fase de conexión se
/// implementa con HTTP (`ConsultasRepoHttp`) SIN cambiar la firma de los
/// métodos, de modo que la vista, su ViewModel y los tests no cambian
/// (mismo contrato que `ReservaRepo` del plan móvil 0).
abstract interface class ConsultasRepo {
  /// Consultas realizadas del paciente, DE LA MÁS RECIENTE A LA MÁS
  /// ANTIGUA (mockup: `obtenerConsultasPaciente` ordena desc por fecha).
  /// TODO(fase-conexion): el endpoint agrupa el listado (RF-12) y acepta
  /// los filtros avanzados (fecha/especialidad/médico/orden) que hoy el
  /// mock deja documentados en `ConsultasRepoMock`.
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(String pacienteId);

  /// Marca como leídas las notificaciones de "nueva consulta registrada"
  /// del paciente y devuelve el mensaje de la pendiente UNA sola vez por
  /// sesión; `null` cuando no queda nada sin leer (mockup:
  /// `marcarNotificacionLeida`).
  Future<String?> marcarNotificacionLeida(String pacienteId);

  /// Detalle clínico completo de una consulta (RF-13
  /// `GET /api/consultas/{id}`, plan Móvil 7 §2.2): trae el motivo, el
  /// tratamiento indicado y las instrucciones de seguimiento que el
  /// resumen RF-12 NO trae. El modelo sale con `traeHora: false` (la
  /// fecha del contrato es LocalDate) y el resto de los datos ya
  /// resueltos por el backend (médico/especialidad — cero contexto). No
  /// encontrada → `ArgumentError` (inexistente o ajena). Instantáneo en
  /// el modo demo (lookup en su fuente) y lectura real en HTTP.
  Future<ConsultaClinica> detalleConsulta(String consultaId);
}
