import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';

import '../../support/token_provider_fijo.dart';

const _urlBase = 'http://backend.local';

http.Response respuestaOk() => http.Response(
      '{"ok": true}',
      200,
      headers: {'content-type': 'application/json'},
    );

/// Provider que NO tiene sesión (`null`), como `SesionActual` vacía.
class _TokenProviderSinSesion implements TokenProvider {
  const _TokenProviderSinSesion();

  @override
  Future<String?> obtenerToken() async => null;
}

Future<ApiError> falloEsperado(Future<Object?> Function() accion) async {
  try {
    await accion();
    fail('Esperaba un `ApiError` y la llamada terminó sin error.');
  } on ApiError catch (error) {
    return error;
  }
}

void main() {
  group('ApiClient · `sinToken` (regresión §7.1, rutas públicas)', () {
    test('post SIN la flag y sin token disponible → ErrorSesion ANTES de red',
        () async {
      var peticiones = 0;
      final cliente = ApiClient(
        tokenProvider: const TokenProviderFijo(''),
        baseUrl: _urlBase,
        cliente: MockClient((p) async {
          peticiones++;
          return respuestaOk();
        }),
      );

      final error = await falloEsperado(() => cliente.post('/api/cualquier'));

      expect(error.runtimeType, ErrorSesion);
      expect(error.mensajeDeBackend, 'No se pudo validar la sesión.');
      // El fake client NUNCA recibió una petición: la falla es local.
      expect(peticiones, 0);
    });

    test('post con `sinToken: true` NO exige token y NO envía Authorization',
        () async {
      late http.Request capturada;
      final cliente = ApiClient(
        // Token VACÍO: si la flag se ignorara, se lanzaría ErrorSesion.
        tokenProvider: const TokenProviderFijo(''),
        baseUrl: _urlBase,
        cliente: MockClient((p) async {
          capturada = p;
          return respuestaOk();
        }),
      );

      final resultado = await cliente.post(
        '/api/auth/login',
        sinToken: true,
        cuerpo: {'email': 'juan.perez@dominio.com', 'password': 'clave-123'},
      );

      expect(resultado['ok'], isTrue);
      expect(capturada.method, 'POST');
      expect(capturada.url.toString(), '$_urlBase/api/auth/login');
      // NO envía Authorization (rutas públicas del backend: permitAll).
      expect(capturada.headers.containsKey('Authorization'), isFalse);
      // Headers SOLO Accept + Content-Type.
      expect(capturada.headers['Accept'], 'application/json');
      expect(
        capturada.headers['Content-Type']!.split(';').first,
        'application/json',
      );
      expect(
        capturada.body,
        '{"email":"juan.perez@dominio.com","password":"clave-123"}',
      );
    });

    test('post sin la flag y CON token disponible → SÍ envía Authorization '
        '(regresión: el default es retrocompatible)', () async {
      late http.Request capturada;
      final cliente = ApiClient(
        tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
        baseUrl: _urlBase,
        cliente: MockClient((p) async {
          capturada = p;
          return respuestaOk();
        }),
      );

      await cliente.post('/api/turnos', cuerpo: {'capacidadMaxima': 12});

      expect(capturada.headers['Authorization'], 'Bearer jwt-de-prueba');
      expect(capturada.headers['Accept'], 'application/json');
    });

    test('provider nulo sin la flag → ErrorSesion ANTES de red (get intacto)',
        () async {
      var peticiones = 0;
      final cliente = ApiClient(
        tokenProvider: const _TokenProviderSinSesion(),
        baseUrl: _urlBase,
        cliente: MockClient((p) async {
          peticiones++;
          return respuestaOk();
        }),
      );

      final error = await falloEsperado(() => cliente.get('/api/turnos'));

      expect(error.runtimeType, ErrorSesion);
      expect(peticiones, 0);
    });

    test('provider nulo CON `sinToken: true` → la llamada SÍ sale', () async {
      var peticiones = 0;
      final cliente = ApiClient(
        tokenProvider: const _TokenProviderSinSesion(),
        baseUrl: _urlBase,
        cliente: MockClient((p) async {
          peticiones++;
          return respuestaOk();
        }),
      );

      final resultado = await cliente.post('/api/auth/login', sinToken: true);

      expect(peticiones, 1);
      expect(resultado['ok'], isTrue);
    });
  });
}
