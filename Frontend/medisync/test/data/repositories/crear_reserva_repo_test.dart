// Tests de la fábrica única `crearReservaRepo` (CU 2.2 — plan §4.3, swap del
// plan §2 a `TokenProviderSesion` completo con CU 1.1). No hay modo demo en
// la aplicación (retiro del merge de la fase de conexión — commit b1c292f
// «Fix uso real»): la fábrica crea SIEMPRE la vía HTTP.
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
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';

void main() {
  group('crearReservaRepo · el punto de swap (§4.3 / §2)', () {
    test('crea la vía HTTP DECORADA con el cache del catálogo '
        '(ReservaRepoConCacheCatalogo envolviendo el ReservaRepoHttp — '
        'plan-movil-7 D1)', () {
      expect(crearReservaRepo(), isA<ReservaRepoConCacheCatalogo>());
    });

    test('sin sesion (null) → HTTP decorado que lanza ErrorSesion al primer '
        'uso (TokenProvider sin token: guard ANTES de la red, nada de '
        'tokens falsos)', () async {
      final repo = crearReservaRepo(sesion: null);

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
        final repo = crearReservaRepo(sesion: SesionActual());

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
        crearReservaRepo(sesion: SesionActual()),
        isA<ReservaRepoConCacheCatalogo>(),
      );
    });
  });

  // ===========================================================================
  // `historialReservasPaciente` (RF-10 §5.2): la fábrica SOLO devuelve HTTP
  // (el modo `demo` se retiró con el merge de la fase de conexión — commit
  // b1c292f «Fix uso real»), así que el guard de sesión corta ANTES de la
  // red también en la lectura filtrada. El comportamiento del mock con
  // filtros se cubre completo en `reserva_repo_mock_test.dart` (grupo
  // «historialReservasPaciente (RF-10 con filtros)»).
  // ===========================================================================
  group('crearReservaRepo · historialReservasPaciente (RF-10 con filtros)', () {
    test('sin sesion → la lectura filtrada TAMBIÉN corta ANTES de la red '
        '(ErrorSesion del guard, sin tokens falsos)', () async {
      final repo = crearReservaRepo(sesion: null);

      expect(
        repo.historialReservasPaciente(
          '1',
          filtros: (
            especialidadId: 3,
            desde: null,
            hasta: null,
            orden: null,
          ),
        ),
        throwsA(isA<ErrorSesion>()),
      );
    });
  });
}
