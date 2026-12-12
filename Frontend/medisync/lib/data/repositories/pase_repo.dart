import '../../domain/models/pase_consulta.dart';
import '../../domain/models/pase_paciente.dart';
import '../services/api_client.dart';

/// Pases del paciente de la sesión (`GET /api/pases`): para qué especialidad
/// son y hasta cuándo valen.
abstract interface class PasesPacienteRepo {
  Future<List<PasePaciente>> listarMisPases();
}

class PasesPacienteRepoHttp implements PasesPacienteRepo {
  const PasesPacienteRepoHttp(this.api);

  final ApiClient api;

  @override
  Future<List<PasePaciente>> listarMisPases() async {
    final respuesta = await api.getList('/api/pases');
    return [
      for (final item in respuesta)
        if (item is Map<String, dynamic>)
          PasePaciente.fromJson(item)
        else
          throw const FormatException('El servidor devolvió un pase inválido.'),
    ];
  }
}

/// Pases de una consulta del médico (CU 5.2): los que ya originó y los que
/// se le agregan después de registrada.
abstract interface class PaseRepository {
  /// `GET /api/consultas/{id}/pases`.
  Future<List<PaseDeConsulta>> listarDeConsulta(int consultaId);

  /// `POST /api/consultas/{id}/pases`: devuelve todos los pases de la consulta.
  Future<List<PaseDeConsulta>> agregar(
    int consultaId,
    List<PaseSolicitado> pases,
  );
}

class PaseRepositoryHttp implements PaseRepository {
  const PaseRepositoryHttp(this.api);

  final ApiClient api;

  @override
  Future<List<PaseDeConsulta>> listarDeConsulta(int consultaId) async {
    final respuesta = await api.getList('/api/consultas/$consultaId/pases');
    return [for (final item in respuesta) PaseDeConsulta.fromJson(item)];
  }

  @override
  Future<List<PaseDeConsulta>> agregar(
    int consultaId,
    List<PaseSolicitado> pases,
  ) async {
    final respuesta = await api.postList(
      '/api/consultas/$consultaId/pases',
      cuerpo: {
        'pases': [for (final pase in pases) pase.toJson()],
      },
    );
    return [for (final item in respuesta) PaseDeConsulta.fromJson(item)];
  }
}

/// Una página de consultas realizadas y el total que coincide con el filtro.
typedef PaginaConsultasRealizadas = ({
  List<ConsultaRealizada> consultas,
  int total,
});

/// Criterios para ordenar las consultas realizadas (los que acepta el backend).
enum OrdenConsultasRealizadas { fecha, paciente }

/// «Otorgar pase» (CU 5.2): consultas que registró el médico de la sesión
/// (`GET /api/consultas/realizadas`).
abstract interface class ConsultasRealizadasRepository {
  /// [paciente] busca por nombre o cédula; [fecha], las de ese día. Por
  /// defecto, de la más reciente a la más vieja.
  Future<PaginaConsultasRealizadas> listar({
    String? paciente,
    DateTime? fecha,
    OrdenConsultasRealizadas orden = OrdenConsultasRealizadas.fecha,
    bool ascendente = false,
    int pagina = 0,
  });
}

class ConsultasRealizadasRepositoryHttp
    implements ConsultasRealizadasRepository {
  const ConsultasRealizadasRepositoryHttp(this.api);

  static const tamanoPagina = 20;

  final ApiClient api;

  @override
  Future<PaginaConsultasRealizadas> listar({
    String? paciente,
    DateTime? fecha,
    OrdenConsultasRealizadas orden = OrdenConsultasRealizadas.fecha,
    bool ascendente = false,
    int pagina = 0,
  }) async {
    final texto = paciente?.trim() ?? '';
    final respuesta = await api.get(
      '/api/consultas/realizadas',
      query: {
        if (texto.isNotEmpty) 'paciente': texto,
        if (fecha != null) 'fecha': fechaIso(fecha),
        'orden': '${orden.name},${ascendente ? 'asc' : 'desc'}',
        'pagina': '$pagina',
        'tamano': '$tamanoPagina',
      },
    );
    final contenido = respuesta['contenido'];
    final total = respuesta['totalElementos'];
    if (contenido is! List || total is! num) {
      throw const FormatException(
        'El servidor devolvió un listado de consultas inválido.',
      );
    }
    return (
      consultas: [
        for (final item in contenido) ConsultaRealizada.fromJson(item),
      ],
      total: total.toInt(),
    );
  }
}
