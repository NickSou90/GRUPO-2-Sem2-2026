import '../../domain/models/consulta_clinica.dart';
import '../../domain/models/catalogos.dart';
import '../../domain/models/filtro_historia_clinica.dart';

/// Fuente de datos de la Historia Clínica del paciente (RF-12/RF-13, plan
/// móvil 3 §4.1/§5). El listado aplica filtros de especialidad/fecha y
/// ordenamiento desde el backend; los detalles se cargan bajo demanda.
abstract interface class ConsultasRepo {
  /// Consultas realizadas del paciente autenticado, filtrables por
  /// especialidad y rango inclusivo de fechas, con orden cronológico.
  Future<List<ConsultaClinica>> obtenerConsultasPaciente(
    String pacienteId, {
    int? especialidadId,
    DateTime? desde,
    DateTime? hasta,
    OrdenConsultasHistoria orden = OrdenConsultasHistoria.descendente,
  });

  /// Catálogo real para construir el filtro por especialidad.
  Future<List<Especialidad>> listarEspecialidades();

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
