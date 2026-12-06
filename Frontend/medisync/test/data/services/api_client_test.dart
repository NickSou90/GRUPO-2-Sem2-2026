import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';

const urlBase = 'http://backend.local';
const tokenFijo = TokenProviderFijo('jwt-de-prueba');

ApiClient clienteCon(http.Client clienteHttp) => ApiClient(
      tokenProvider: tokenFijo,
      baseUrl: urlBase,
      cliente: clienteHttp,
    );

http.Response respuestaJson(int status, Map<String, Object?> cuerpo) => http.Response(
      jsonEncode(cuerpo),
      status,
      headers: {'content-type': 'application/json'},
    );

http.Response detalleDe(int status, String titulo, String detalle) => respuestaJson(status, {
      'type': 'about:blank',
      'title': titulo,
      'detail': detalle,
      'status': status,
    });

Future<ApiError> falloEsperado(
  Future<Object?> Function() accion,
  Type tipo,
) async {
  try {
    await accion();
    fail('Esperaba $tipo y la llamada terminó sin error.');
  } on ApiError catch (error) {
    expect(error.runtimeType, tipo);
    return error;
  }
}

void main() {
  group('ApiClient · respuestas exitosas', () {
    test('200 con JSON devuelve el mapa decodificado', () async {
      final cliente = clienteCon(MockClient(
        (p) async => respuestaJson(200, {'id': 51, 'estado': 'HABILITADO'}),
      ));

      final resultado = await cliente.get('/api/turnos/formulario-alta');

      expect(resultado['id'], 51);
      expect(resultado['estado'], 'HABILITADO');
    });

    test('POST serializa el body JSON y envía Authorization Bearer', () async {
      late http.Request capturada;
      final cliente = clienteCon(MockClient((p) async {
        capturada = p;
        return respuestaJson(201, {'id': 51, 'estado': 'HABILITADO'});
      }));

      await cliente.post('/api/turnos', cuerpo: {
        'diaSemana': 'LUNES',
        'horaInicio': '09:00:00',
        'capacidadMaxima': 12,
      });

      expect(capturada.method, 'POST');
      expect(capturada.url.toString(), '$urlBase/api/turnos');
      expect(capturada.headers['Authorization'], 'Bearer jwt-de-prueba');
      expect(capturada.headers['Content-Type']!.split(';').first, 'application/json');
      expect((jsonDecode(capturada.body) as Map)['diaSemana'], 'LUNES');
    });

    test('POST admite JSON crudo (el preview espera la string "TEMPORAL")', () async {
      late http.Request capturada;
      final cliente = clienteCon(MockClient((p) async {
        capturada = p;
        return respuestaJson(200, {'tipo': 'TEMPORAL'});
      }));

      await cliente.post('/api/turnos/51/suspension/previsualizar', cuerpo: 'TEMPORAL');

      expect(capturada.body, '"TEMPORAL"');
    });

    test('GET arma los query parameters', () async {
      late Uri uriCapturada;
      final cliente = clienteCon(MockClient((p) async {
        uriCapturada = p.url;
        return respuestaJson(200, {
          'contenido': [],
          'pagina': 0,
          'tamano': 100,
          'totalElementos': 0,
        });
      }));

      await cliente.get(
        '/api/turnos',
        query: {'consultorioId': '2', 'pagina': '0', 'tamano': '100', 'orden': 'id,asc'},
      );

      expect(uriCapturada.path, '/api/turnos');
      expect(uriCapturada.queryParameters['consultorioId'], '2');
      expect(uriCapturada.queryParameters['orden'], 'id,asc');
    });

    test('DELETE no exige body JSON en la respuesta', () async {
      final cliente = clienteCon(
        MockClient((p) async => http.Response('', 204)),
      );

      await expectLater(cliente.delete('/api/turnos/51'), completes);
    });

    test('DELETE con cuerpo lo manda como JSON con Authorization', () async {
      late http.Request capturada;
      final cliente = clienteCon(MockClient((p) async {
        capturada = p;
        return http.Response('', 204);
      }));

      await cliente.delete(
        '/api/notificaciones/dispositivos',
        cuerpo: {'token': 'tok-fcm'},
      );

      expect(capturada.method, 'DELETE');
      expect(capturada.headers['Authorization'], 'Bearer jwt-de-prueba');
      expect(capturada.headers['Content-Type'], contains('application/json'));
      expect(jsonDecode(capturada.body), {'token': 'tok-fcm'});
    });
  });

  group('ApiClient · clasificación de errores ProblemDetail', () {
    test('400 → ErrorDatosInvalidos con el detail', () async {
      final cliente = clienteCon(MockClient(
        (p) async => detalleDe(
          400,
          'Datos de turno inválidos',
          'La hora de fin debe ser posterior a la de inicio.',
        ),
      ));

      final error = await falloEsperado(
        () => cliente.post('/api/turnos', cuerpo: {'capacidadMaxima': 0}),
        ErrorDatosInvalidos,
      );
      expect(error.mensajeDeBackend, 'La hora de fin debe ser posterior a la de inicio.');
      expect(error.status, 400);
    });

    test('404 → ErrorNoEncontrado con el detail', () async {
      final cliente = clienteCon(MockClient(
        (p) async => detalleDe(404, 'Turno inexistente', 'No existe el turno 999.'),
      ));

      final error = await falloEsperado(
        () => cliente.post('/api/turnos/999/suspension/previsualizar', cuerpo: 'TEMPORAL'),
        ErrorNoEncontrado,
      );
      expect(error.mensajeDeBackend, 'No existe el turno 999.');
    });

    test('409 → ErrorConflicto', () async {
      final cliente = clienteCon(MockClient(
        (p) async => detalleDe(409, 'Solapamiento de turno', 'Conflicto en la franja 09:00-12:00.'),
      ));

      final error = await falloEsperado(
        () => cliente.post('/api/turnos', cuerpo: {}),
        ErrorConflicto,
      );
      expect(error.status, 409);
    });

    test('500 con JSON sin detail → ErrorServidor con mensaje genérico', () async {
      final cliente = clienteCon(MockClient(
        (p) async => respuestaJson(500, {'timestamp': 1}),
      ));

      final error = await falloEsperado(
        () => cliente.get('/api/turnos/formulario-alta'),
        ErrorServidor,
      );
      expect(error.mensajeDeBackend, 'Ocurrió un problema del servidor.');
      expect(error.status, 500);
    });
  });

  group('ApiClient · respuestas que no son ProblemDetail', () {
    test('401 con reto Basic (no JSON) → ErrorSesion sin crashear', () async {
      final cliente = clienteCon(MockClient(
        (p) async => http.Response('Www-Authenticate: Basic realm="Realm"', 401),
      ));

      final error = await falloEsperado(() => cliente.get('/api/turnos'), ErrorSesion);
      expect(error.mensajeDeBackend, 'No se pudo validar la sesión.');
    });

    test('404 sin body JSON (controller sin handler) → ErrorNoEncontrado genérico', () async {
      final cliente = clienteCon(MockClient(
        (p) async => http.Response('<html>error</html>', 404),
      ));

      final error = await falloEsperado(
        () => cliente.get('/api/turnos', query: {'consultorioId': '2'}),
        ErrorNoEncontrado,
      );
      expect(error.mensajeDeBackend, 'No se encontró el recurso solicitado.');
    });
  });

  group('ApiClient · transporte', () {
    test('fallo de red → ErrorConexion', () async {
      final cliente = clienteCon(MockClient(
        (p) async => throw const SocketException('sin conexión'),
      ));

      final error = await falloEsperado(() => cliente.get('/api/turnos'), ErrorConexion);
      expect(error.mensajeDeBackend, 'No se pudo conectar con el servidor.');
      expect((error as ErrorConexion).causa, contains('sin conexión'));
    });

    test('ClientException (web) → mensaje amable, no el texto técnico', () async {
      final cliente = clienteCon(MockClient(
        (p) async => throw http.ClientException('Failed to fetch'),
      ));

      final error = await falloEsperado(() => cliente.get('/api/turnos'), ErrorConexion);
      expect(error.mensajeDeBackend, 'No se pudo conectar con el servidor.');
      expect(error.mensajeDeBackend, isNot(contains('ClientException')));
    });

    test('timeout → ErrorConexion', () async {
      final cliente = ApiClient(
        tokenProvider: tokenFijo,
        baseUrl: urlBase,
        timeout: const Duration(milliseconds: 50),
        cliente: MockClient(
          (p) async => Future.delayed(const Duration(seconds: 1), () => respuestaJson(200, {})),
        ),
      );

      await falloEsperado(() => cliente.get('/api/turnos'), ErrorConexion);
    });

    test('sin token: no se conecta y lanza ErrorSesion', () async {
      var llamado = false;
      final cliente = ApiClient(
        tokenProvider: const TokenProviderFijo('   '),
        baseUrl: urlBase,
        cliente: MockClient((p) async {
          llamado = true;
          return respuestaJson(200, {});
        }),
      );

      await falloEsperado(() => cliente.get('/api/turnos'), ErrorSesion);
      expect(llamado, isFalse);
    });
  });

  // Los ProblemDetail del backend llegan como `application/problem+json`
  // SIN charset: `http` los decodificaría como Latin-1 («mÃ©dico»).
  group('ApiClient · acentos (UTF-8 sin charset)', () {
    http.Response bytesUtf8(int status, Map<String, Object?> cuerpo,
            String tipo) =>
        http.Response.bytes(
          utf8.encode(jsonEncode(cuerpo)),
          status,
          headers: {'content-type': tipo},
        );

    test('el detail de un 409 conserva tildes y eñes', () async {
      final cliente = clienteCon(MockClient(
        (p) async => bytesUtf8(
          409,
          {
            'title': 'Conflicto',
            'detail': 'El médico ya tiene un turno asignado en ese día y horario.',
          },
          'application/problem+json',
        ),
      ));

      final error = await falloEsperado(
        () => cliente.post('/api/turnos', cuerpo: const {}),
        ErrorConflicto,
      );

      expect(
        error.mensajeDeBackend,
        'El médico ya tiene un turno asignado en ese día y horario.',
      );
    });

    test('el detail de un 401 sin token conserva la eñe', () async {
      final cliente = clienteCon(MockClient(
        (p) async => bytesUtf8(
          401,
          {'detail': 'El correo o la contraseña son incorrectos.'},
          'application/problem+json',
        ),
      ));

      final error = await falloEsperado(
        () => cliente.post('/api/auth/login', cuerpo: const {}, sinToken: true),
        ErrorSesion,
      );

      expect(error.mensajeDeBackend, 'El correo o la contraseña son incorrectos.');
    });

    test('un 200 sin charset también se lee en UTF-8', () async {
      final cliente = clienteCon(MockClient(
        (p) async => bytesUtf8(
          200,
          {'nombre': 'Cardiología', 'padron': 'Padrón'},
          'application/json',
        ),
      ));

      final resultado = await cliente.get('/api/especialidades/1');

      expect(resultado['nombre'], 'Cardiología');
      expect(resultado['padron'], 'Padrón');
    });
  });
}
