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
// ⚠ SWAP PENDIENTE con CU 1.1: cuando habite el módulo de sesión real,
// reemplazar el `TokenProviderFijo('jwt-de-prueba')` SOLO dentro de esta
// fábrica (punto único del plan §2 / §4.3) — pantallas y VM siguen
// inyectando/ conociendo `ReservaRepo` y `ApiError` nada más.
import '../services/api_client.dart';
import '../services/token_provider.dart';
import 'reserva_repo.dart';
import 'reserva_repo_http.dart';
import 'reserva_repo_mock.dart';

/// Devuelve la fuente de datos del CU 2.2 según el modo de ejecución:
///
/// * default (sin defines): [ReservaRepoHttp] contra el backend real.
/// * `--dart-define=MEDISYNC_DEMO=true`: [ReservaRepoMock] (demo sin backend).
/// * `demo: true/false` por parámetro fuerza el modo (para tests y QA
///   manual). La llamada sin argumento queda ligada al define de compilación.
///
/// En `flutter test` el define no viaja: el default equivale a `demo: false`
/// (HTTP). Los widget tests SIEMPRE inyectan sus fakes por constructor, así
/// que nunca tocan la red.
ReservaRepo crearReservaRepo({
  bool demo = const bool.fromEnvironment('MEDISYNC_DEMO'),
}) =>
    demo
        ? ReservaRepoMock()
        : ReservaRepoHttp(
            ApiClient(tokenProvider: const TokenProviderFijo('jwt-de-prueba')),
          );
