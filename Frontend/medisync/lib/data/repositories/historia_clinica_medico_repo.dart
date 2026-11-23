import '../../domain/models/antecedentes_paciente.dart';
import '../../domain/models/consulta_clinica.dart';
import '../services/api_client.dart';

/// Historia clínica de un paciente vista por el médico (RF-14): todas sus
/// consultas, también las de otros médicos. Solo para pacientes que
/// reservaron con el médico de la sesión (si no, el backend responde 403).
abstract interface class HistoriaClinicaMedicoRepository {
  /// `GET /api/historia-clinica/pacientes/{id}`, de la más reciente a la más
  /// vieja (todas las páginas).
  Future<List<ConsultaClinica>> consultasDelPaciente(int pacienteId);

  /// `GET /api/consultas/{id}`: motivo, tratamiento y seguimiento.
  Future<ConsultaClinica> detalle(String consultaId);

  /// `GET /api/historia-clinica/pacientes/{id}/antecedentes`: enfermedades y
  /// alergias del paciente.
  Future<AntecedentesPaciente> antecedentes(int pacienteId);
}

class HistoriaClinicaMedicoRepositoryHttp
    implements HistoriaClinicaMedicoRepository {
  const HistoriaClinicaMedicoRepositoryHttp(this.api);

  static const _tamano = 100;

  final ApiClient api;

  @override
  Future<List<ConsultaClinica>> consultasDelPaciente(int pacienteId) async {
    final consultas = <ConsultaClinica>[];
    for (var pagina = 0; ; pagina++) {
      final respuesta = await api.get(
        '/api/historia-clinica/pacientes/$pacienteId',
        query: {'orden': 'DESC', 'pagina': '$pagina', 'tamano': '$_tamano'},
      );
      final contenido = respuesta['contenido'];
      final total = respuesta['totalElementos'];
      if (contenido is! List || total is! num) {
        throw const FormatException(
          'El servidor devolvió una historia clínica inválida.',
        );
      }
      for (final item in contenido) {
        if (item is! Map) {
          throw const FormatException(
            'El servidor devolvió una consulta inválida.',
          );
        }
        consultas.add(
          ConsultaClinica.desdeConsultaResumenDto(
            Map<String, Object?>.from(item),
          ),
        );
      }
      if (contenido.isEmpty || consultas.length >= total) break;
    }
    return List.unmodifiable(consultas);
  }

  @override
  Future<ConsultaClinica> detalle(String consultaId) async {
    final respuesta = await api.get(
      '/api/consultas/${Uri.encodeComponent(consultaId)}',
    );
    return ConsultaClinica.desdeConsultaDetalleDto(respuesta);
  }

  @override
  Future<AntecedentesPaciente> antecedentes(int pacienteId) async {
    final respuesta = await api.get(
      '/api/historia-clinica/pacientes/$pacienteId/antecedentes',
    );
    return AntecedentesPaciente.desdeJson(respuesta);
  }
}
