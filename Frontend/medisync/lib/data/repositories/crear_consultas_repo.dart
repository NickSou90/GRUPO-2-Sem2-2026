// Fábrica Única de fuente de datos de la Historia Clínica (RF-12/RF-13/
// RF-35 — plan Móvil 7 §2.4/F8) — PARALELA a la de reservas
// (`crear_reserva_repo.dart`, el patrón del swap ya ejecutado 071a83b):
// único lugar que compone la implementación real (`ApiClient` +
// `TokenProvider`). Nada de vistas/VMs conoce el cable de la API: el swap
// queda encapsulado acá. Default = HTTP (`ConsultasRepoHttp`, base
// `--dart-define=API_BASE_URL` del ApiClient); con
// `--dart-define=MEDISYNC_DEMO=true` se conserva el `ConsultasRepoMock`
// para el flujo demo sin backend.
//
// ⚠ NO toca la fábrica de reservas: cada dominio compone SU fuente en el
// su propio archivo (misma estructura, cero acoplamiento cross-repo).
//
// En `flutter test` el define no viaja: el default equivale a `demo: false`
// (HTTP). Los widget tests SIEMPRE inyectan sus fakes por constructor, así
// que nunca tocan la red.
import '../services/api_client.dart';
import '../services/sesion_actual.dart';
import 'consultas_repo.dart';
import 'consultas_repo_http.dart';
import 'consultas_repo_mock.dart';

/// Devuelve la fuente de datos de la Historia Clínica (RF-12/13/35):
///
/// * default (sin defines): [ConsultasRepoHttp] contra el backend real.
/// * `--dart-define=MEDISYNC_DEMO=true`: [ConsultasRepoMock] (demo sin
///   backend).
/// * `demo: true/false` por parámetro fuerza el modo (para tests y QA
///   manual). La llamada sin argumento queda ligada al define de
///   compilación.
///
/// [sesion] es la sesión real del app (llega desde `app.dart` vía el
/// router): el HTTP la alimenta al `TokenProviderSesion` del seam oficial
/// `TokenProvider`. Si llega SIN sesión (`null`, p. ej. en tests
/// aislados), se usa una `SesionActual` vacía: `obtenerToken()` devuelve
/// null y `ApiClient` lanza `ErrorSesion` al primer uso — comportamiento
/// CORRECTO para el usuario sin logear (la pantalla muestra el banner del
/// `ApiError`). Nada de tokens falsos — idem `crearReservaRepo`.
ConsultasRepo crearConsultasRepo({
  SesionActual? sesion,
  bool demo = const bool.fromEnvironment('MEDISYNC_DEMO'),
}) =>
    demo
        ? ConsultasRepoMock()
        : ConsultasRepoHttp(
            ApiClient(tokenProvider: TokenProviderSesion(sesion ?? SesionActual())),
          );
