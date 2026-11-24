import '../../domain/models/antecedentes_paciente.dart';
import '../../domain/models/consulta.dart';
import '../../domain/models/pase_consulta.dart';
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
    List<PaseSolicitado> pases = const [],
    CambiosAntecedentes? enfermedades,
    CambiosAntecedentes? alergias,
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
    List<PaseSolicitado> pases = const [],
    CambiosAntecedentes? enfermedades,
    CambiosAntecedentes? alergias,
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
        if (pases.isNotEmpty)
          'pases': [for (final pase in pases) pase.toJson()],
        // Solo los cambios: se aplican junto con la consulta.
        if (enfermedades != null && !enfermedades.vacio)
          'enfermedades': enfermedades.toJson(),
        if (alergias != null && !alergias.vacio) 'alergias': alergias.toJson(),
      },
    );
    return Consulta.fromJson(respuesta);
  }
}

/// FÃ¡brica Ãºnica del CU 5.1 (RF-16): el ÃšNICO lugar que compone `ApiClient`
/// + `TokenProvider` para registrar consultas. Nada de vistas/VMs conoce el
/// cable de la API.
///
/// SWAP completado (mismo plan/Â§2 que `crearReservaRepo`): el
/// `TokenProviderFijo(String.fromEnvironment('API_AUTH_TOKEN'))` se permutÃ³
/// por [TokenProviderSesion] â€” cero tokens falsos/define-driven. [sesion] es
/// la sesiÃ³n real del app (llega desde el router): si llega sin sesiÃ³n o con
/// `SesionActual` aÃºn vacÃ­a, `obtenerToken()` devuelve null y el `ApiClient`
/// lanza `ErrorSesion` al primer uso ANTES de tocar la red â€” comportamiento
/// CORRECTO para el usuario sin logear (la vista muestra el banner). En
/// `flutter test` los widget tests SIEMPRE inyectan su fake por constructor.
ConsultaRepository crearConsultaRepository({SesionActual? sesion}) =>
    ConsultaRepositoryHttp(
      ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
    );
