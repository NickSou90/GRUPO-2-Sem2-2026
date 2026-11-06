import '../services/api_client.dart';
import '../services/sesion_actual.dart';
import 'reserva_repo.dart';
import 'reserva_repo_http.dart';

/// Crea el repositorio HTTP del CU 2.2. No hay modo demo en la aplicación:
/// sin sesión, el [ApiClient] devuelve `ErrorSesion` sin inventar datos.
ReservaRepo crearReservaRepo({SesionActual? sesion}) => ReservaRepoHttp(
  ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
);
