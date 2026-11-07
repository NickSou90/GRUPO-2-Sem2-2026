/// Fuente del token de sesión para las llamadas del [ApiClient].
abstract class TokenProvider {
  /// Devuelve el token de la sesión activa, o `null` si no hay sesión.
  Future<String?> obtenerToken();
}
