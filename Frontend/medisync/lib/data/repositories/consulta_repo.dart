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

/// Fábrica única del CU 5.1 (RF-16): el ÚNICO lugar que compone `ApiClient`
/// + `TokenProvider` para registrar consultas. Nada de vistas/VMs conoce el
/// cable de la API.
///
/// SWAP completado (mismo plan/§2 que `crearReservaRepo`): el
/// `TokenProviderFijo(String.fromEnvironment('API_AUTH_TOKEN'))` se permutó
/// por [TokenProviderSesion] — cero tokens falsos/define-driven. [sesion] es
/// la sesión real del app (llega desde el router): si llega sin sesión o con
/// `SesionActual` aún vacía, `obtenerToken()` devuelve null y el `ApiClient`
/// lanza `ErrorSesion` al primer uso ANTES de tocar la red — comportamiento
/// CORRECTO para el usuario sin logear (la vista muestra el banner). En
/// `flutter test` los widget tests SIEMPRE inyectan su fake por constructor.
ConsultaRepository crearConsultaRepository({SesionActual? sesion}) =>
    ConsultaRepositoryHttp(
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
    );

