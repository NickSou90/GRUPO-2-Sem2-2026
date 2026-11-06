// Fábrica Única de fuente de datos de la reserva (CU 2.2, fase lógica —
// plan §4.3).
//
// ÚNICO lugar que compone la implementación real: `ApiClient` +
// `TokenProvider`. Nada de vistas/VMs conoce el cable de la API: el swap
// queda encapsulado acá. Default = HTTP (`ReservaRepoHttp`, base
// `--dart-define=API_BASE_URL` del ApiClient); con
// `--dart-define=MEDISYNC_DEMO=true` se conserva el `ReservaRepoMock` para
// el flujo demo sin backend (herramienta de QA del plan — regla de la fase
// lógica §2: «no es una feature productiva, se mantiene indefinidamente»).
//
// SWAP del plan §2 COMPLETADO (CU 1.1 mergeada): el `TokenProviderFijo
// ('jwt-de-prueba')` se permutó por `TokenProviderSesion` SOLO dentro de esta
// fábrica (punto único §2/§4.3) — pantallas y VM siguen inyectando/conociendo
// `ReservaRepo` y `ApiError` nada más. Cero hardcodeos de tokens.
//
// CACHÉ del plan-movil-7 (D1): la rama HTTP queda DECORADA con
// `ReservaRepoConCacheCatalogo` — la fábrica es el punto único de wiring, así
// que ninguna pantalla/VM cambió (el catálogo de reserva se cachea; los
// turnos/ocupación siguen sin cachear: dato vivo, tabla §1.3 del plan). La
// rama demo NO se toca (D9 y tabla §1.3): el mock es instantáneo, envolverlo
// solo agrega ruido.
// ⚠ NO toques otros repos: `orden_emision_repo`, `especialidad_repo`,
// `csv_import_repo` mantienen sus propios stubs; sus swaps van en SUS PRs.
import '../services/api_client.dart';
import '../services/sesion_actual.dart';
import 'almacen_local.dart';
import 'reserva_repo.dart';
import 'reserva_repo_cache.dart';
import 'reserva_repo_http.dart';
import 'reserva_repo_mock.dart';

/// Devuelve la fuente de datos del CU 2.2 según el modo de ejecución:
///
/// * default (sin defines): [ReservaRepoConCacheCatalogo] que envuelve al
///   [ReservaRepoHttp] contra el backend real (plan-movil-7 D1).
/// * `--dart-define=MEDISYNC_DEMO=true`: [ReservaRepoMock] (demo sin backend,
///   SIN envolver — D9).
/// * `demo: true/false` por parámetro fuerza el modo (para tests y QA
///   manual). La llamada sin argumento queda ligada al define de compilación.
///
/// [sesion] es la sesión real del app (llega desde `app.dart` vía el router):
/// el HTTP la alimenta al [TokenProviderSesion] del seam oficial `TokenProvider`.
/// Si llega SIN sesión (`null`, p. ej. en tests aislados), se usa una
/// `SesionActual` vacía: `obtenerToken()` devuelve null y `ApiClient` lanza
/// `ErrorSesion` al primer uso — comportamiento CORRECTO para el usuario sin
/// logear (la pantalla muestra el banner del `ApiError`; plan §2: sin login,
/// banner de sesión). Nada de tokens falsos.
///
/// En `flutter test` el define no viaja: el default equivale a `demo: false`
/// (HTTP). Los widget tests SIEMPRE inyectan sus fakes por constructor, así
/// que nunca tocan la red.
ReservaRepo crearReservaRepo({
  SesionActual? sesion,
  bool demo = const bool.fromEnvironment('MEDISYNC_DEMO'),
}) =>
    demo
        ? ReservaRepoMock()
        : ReservaRepoConCacheCatalogo(
            origen: ReservaRepoHttp(
              ApiClient(
                tokenProvider: TokenProviderSesion(sesion ?? SesionActual()),
              ),
            ),
            almacen: AlmacenLocalSharedPreferences(),
          );
