// Tests de la fábrica única `crearReservaRepo` (CU 2.2 — plan §4.3, swap del
// plan §2 a `TokenProviderSesion` completo con CU 1.1). Con `flutter test` el
// `--dart-define=MEDISYNC_DEMO` NO viaja, así que la rama del define equivale
// a `demo: false` (HTTP); los dos modos se cubren a/b por parámetro.
// Construcción de la rama HTTP: desde plan-movil-7 (D1) devuelve el
// DECORATOR `ReservaRepoConCacheCatalogo` que envuelve al `ReservaRepoHttp` —
// ambos son LAZY al construir (solo componen ApiClient/AlmacenLocal, sin
// tocar storage ni red: la red y el sobre quedan en el primer uso).
//
// ⚠ El TIPO interno del `TokenProvider` NO es observable: tanto `_api` en
// `ReservaRepoHttp` como `tokenProvider` en `ApiClient` quedan tras campos
// privados (y la fábrica no expone nada más). El caso de sesión se aserta
// por COMPORTAMIENTO observable: con sesión vacía, la primera llamada lanza
// `ErrorSesion` — `TokenProviderSesion.obtenerToken()` devuelve null y el
// guard de `ApiClient` corta ANTES de tocar la red (cero tokens falsos). El
// decorator delega `confirmarReserva` 1:1 y ese camino NO toca el
// `AlmacenLocal` (RNF-09 intacto), así que esos tests siguen valiendo igual
// con el decorator por delante.
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/repositories/crear_reserva_repo.dart';
import 'package:medisync/data/repositories/reserva_repo_cache.dart';
import 'package:medisync/data/repositories/reserva_repo_mock.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';

void main() {
  group('crearReservaRepo · el punto de swap (§4.3 / §2)', () {
    test('demo: true → ReservaRepoMock (flujo demo sin backend)', () {
      expect(crearReservaRepo(demo: true), isA<ReservaRepoMock>());
    });

    test('demo: false → ReservaRepoConCacheCatalogo envolviendo el HTTP '
        '(backend real por ApiClient + caché del catálogo, plan-movil-7 '
        'D1)', () {
      expect(crearReservaRepo(demo: false), isA<ReservaRepoConCacheCatalogo>());
    });

    test('sin argumento queda en el default del define '
        '(const bool.fromEnvironment(\'MEDISYNC_DEMO\') — false en tests): '
        'HTTP', () {
      // La fábrica usa el define como default; en esta suite no se pasa el
      // define, así que el default es la vía HTTP (dice el plan: default =
      // fuente real; el define solo ACTIVA el mock para demo).
      expect(crearReservaRepo(), isA<ReservaRepoConCacheCatalogo>());
    });

    test('demo: true con sesion no presente → ReservaRepoMock igual '
        '(el demo NO consume sesión)', () {
      expect(
        crearReservaRepo(sesion: SesionActual(), demo: true),
        isA<ReservaRepoMock>(),
      );
    });

    test('sin sesion (null) → HTTP que lanza ErrorSesion al primer uso '
        '(TokenProvider sin token: guard ANTES de la red, nada de tokens '
        'falsos)', () async {
      final repo = crearReservaRepo(demo: false, sesion: null);

      // `confirmarReserva` necesita token → el guard de `ApiClient` lanza
      // `ErrorSesion` antes de abrir socket: la aserción no depende de que
      // haya (o no) backend en localhost:8080.
      expect(
        repo.confirmarReserva(
          turnoId: 1,
          fecha: DateTime(2026),
          hora: '08:00:00',
        ),
        throwsA(isA<ErrorSesion>()),
      );
    });

    test(
      'con sesion poblada pero vacía en memoria → ErrorSesion igual '
      '(el JWT llega cuando CU 1.1 guarda la sesión; test de regresión '
      'del TokenProviderFijo: «jwt-de-prueba» NO volvería a lanzar)',
      () async {
        final repo = crearReservaRepo(demo: false, sesion: SesionActual());

        expect(
          repo.confirmarReserva(
            turnoId: 1,
            fecha: DateTime(2026),
            hora: '08:00:00',
          ),
          throwsA(isA<ErrorSesion>()),
        );
      },
    );

    test('con sesion → HTTP decorado también (la sesión viaja dentro del '
        'ApiClient; el tipo del TokenProvider no es observable desde '
        'afuera)', () {
      expect(
        crearReservaRepo(demo: false, sesion: SesionActual()),
        isA<ReservaRepoConCacheCatalogo>(),
      );
    });
  });
}
