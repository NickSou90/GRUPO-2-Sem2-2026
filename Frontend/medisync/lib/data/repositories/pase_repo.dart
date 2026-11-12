import '../services/api_client.dart';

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
