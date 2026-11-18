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

abstract interface class PaseRepository {
  Future<int> otorgar({
    required String cedulaPaciente,
    required int especialidadId,
    required DateTime vencimiento,
  });
}

class PaseRepositoryHttp implements PaseRepository {
  const PaseRepositoryHttp(this.api);

  final ApiClient api;

  @override
  Future<int> otorgar({
    required String cedulaPaciente,
    required int especialidadId,
    required DateTime vencimiento,
  }) async {
    final respuesta = await api.post(
      '/api/pases',
      cuerpo: {
        'cedulaPaciente': cedulaPaciente.replaceAll(RegExp(r'[^0-9]'), ''),
        'especialidadId': especialidadId,
        'fechaVencimiento': vencimiento.toIso8601String().split('T').first,
      },
    );
    final id = respuesta['id'];
    if (id is! num || id <= 0) {
      throw const FormatException('El servidor devolvió un pase inválido.');
    }
    return id.toInt();
  }
}
