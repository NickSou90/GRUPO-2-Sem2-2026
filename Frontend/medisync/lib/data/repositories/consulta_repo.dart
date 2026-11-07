import '../../domain/models/consulta.dart';
import '../services/api_client.dart';
import '../services/sesion_actual.dart';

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

/// Crea el repositorio HTTP de consultas con el token de [sesion].
/// Sin sesión activa, [ApiClient] lanza `ErrorSesion` antes de acceder a la red.
ConsultaRepository crearConsultaRepository({SesionActual? sesion}) =>
    ConsultaRepositoryHttp(
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
    );
