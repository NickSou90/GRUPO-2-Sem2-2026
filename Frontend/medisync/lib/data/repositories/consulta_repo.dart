import '../../domain/models/consulta.dart';
import '../services/api_client.dart';
import '../services/token_provider.dart';

abstract interface class ConsultaRepository {
  Future<Consulta> registrarConsulta({
    required String cedulaPaciente,
    required int idReserva,
    required String motivoConsulta,
    required String diagnostico,
    required String tratamientoIndicado,
    required String instruccionesSeguimiento,
    String? otrosDatos,
  });
}

class ConsultaRepositoryHttp implements ConsultaRepository {
  const ConsultaRepositoryHttp(this._api);

  final ApiClient _api;

  @override
  Future<Consulta> registrarConsulta({
    required String cedulaPaciente,
    required int idReserva,
    required String motivoConsulta,
    required String diagnostico,
    required String tratamientoIndicado,
    required String instruccionesSeguimiento,
    String? otrosDatos,
  }) async {
    final respuesta = await _api.post(
      '/api/consultas',
      cuerpo: {
        'cedulaPaciente': cedulaPaciente,
        'idReserva': idReserva,
        'motivoConsulta': motivoConsulta,
        'diagnostico': diagnostico,
        'tratamientoIndicado': tratamientoIndicado,
        'instruccionesSeguimiento': instruccionesSeguimiento,
        'otrosDatos': ?otrosDatos,
      },
    );
    return Consulta.fromJson(respuesta);
  }
}

ConsultaRepository crearConsultaRepository([ApiClient? api]) =>
    ConsultaRepositoryHttp(
      api ??
          ApiClient(
            tokenProvider: const TokenProviderFijo(
              String.fromEnvironment('API_AUTH_TOKEN'),
            ),
          ),
    );

