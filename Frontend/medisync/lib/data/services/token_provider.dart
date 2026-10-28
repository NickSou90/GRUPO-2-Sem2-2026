/// Fuente del token de sesión para las llamadas del [ApiClient].
///
/// El módulo de sesión real del funcionario/paciente no está implementado
/// todavía (ver brief de frontend y `SecurityConfig` del backend, que exige
/// `Authorization` en todas las rutas). Las pantallas no conocen el token:
/// lo reciben inyectado desde aquí.
abstract class TokenProvider {
  /// Devuelve el token de la sesión activa, o `null` si no hay sesión.
  Future<String?> obtenerToken();
}

class TokenProviderAnonimo implements TokenProvider {
  // Representa la ausencia de sesión. No genera ni almacena tokens.
  const TokenProviderAnonimo();

  @override
  Future<String?> obtenerToken() async => null;
}

class TokenProviderFijo implements TokenProvider {
  // STUB session — token fijo de prueba hasta que exista el módulo de sesión.
  // Se entrega por constructor: los tests y las pantallas lo inyectan sin
  // acoplarse a la implementación definitiva.
  final String token;

  const TokenProviderFijo(this.token);

  @override
  Future<String?> obtenerToken() async => token;
}
