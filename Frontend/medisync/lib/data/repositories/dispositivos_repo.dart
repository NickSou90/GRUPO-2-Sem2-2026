import '../services/api_client.dart';

/// Registro del token de push (FCM) del celular del paciente, para que el
/// backend le mande los recordatorios de RF-35 y los avisos de RF-16/17.
abstract interface class DispositivosRepo {
  /// `POST /api/notificaciones/dispositivos {token}`: idempotente (204).
  Future<void> registrar(String token);

  /// `DELETE /api/notificaciones/dispositivos {token}`: baja best-effort
  /// (204 siempre, aunque el token no exista).
  Future<void> darDeBaja(String token);
}

class DispositivosRepoHttp implements DispositivosRepo {
  const DispositivosRepoHttp(this._api);

  static const _ruta = '/api/notificaciones/dispositivos';

  final ApiClient _api;

  @override
  Future<void> registrar(String token) async {
    await _api.post(_ruta, cuerpo: {'token': token});
  }

  @override
  Future<void> darDeBaja(String token) =>
      _api.delete(_ruta, cuerpo: {'token': token});
}
