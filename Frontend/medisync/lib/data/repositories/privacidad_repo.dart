import '../services/api_client.dart';
import '../services/sesion_actual.dart';

/// Política de privacidad del paciente (V20 del backend): si le falta aceptar
/// la versión vigente y la aceptación. Los pacientes nuevos la aceptan al
/// registrarse; esto es para quienes ya tenían cuenta.
abstract interface class PrivacidadRepo {
  /// `true` si el paciente autenticado todavía no aceptó la versión vigente.
  Future<bool> aceptacionPendiente();

  /// El paciente autenticado acepta la versión vigente.
  Future<void> aceptar();
}

class PrivacidadRepoHttp implements PrivacidadRepo {
  const PrivacidadRepoHttp(this._api);

  final ApiClient _api;

  @override
  Future<bool> aceptacionPendiente() async {
    // Consulta que el usuario no está esperando: sin el aviso de "Cargando".
    final respuesta = await _api.get(
      '/api/pacientes/privacidad',
      segundoPlano: true,
    );
    return respuesta['pendiente'] == true;
  }

  @override
  Future<void> aceptar() async {
    await _api.post('/api/pacientes/privacidad/aceptacion');
  }
}

/// Repositorio de la política para el portal del paciente: `null` sin sesión
/// real (tests, demo con `--dart-define=MEDISYNC_DEMO=true`), así el aviso no
/// consulta al backend.
PrivacidadRepo? crearPrivacidadRepo(
  SesionActual? sesion, {
  bool demo = const bool.fromEnvironment('MEDISYNC_DEMO'),
}) {
  if (demo || sesion?.sesion == null) return null;
  return PrivacidadRepoHttp(
    ApiClient(tokenProvider: TokenProviderSesion(sesion!)),
  );
}
