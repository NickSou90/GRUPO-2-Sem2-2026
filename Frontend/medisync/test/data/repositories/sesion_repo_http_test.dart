import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/sesion_repo.dart';
import 'package:medisync/data/repositories/sesion_repo_http.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/sesion.dart';

const _urlBase = 'http://backend.local';

const Map<String, Object?> _sesionValida = {
  'accessToken': 'jwt-acceso-de-prueba',
  'refreshToken': 'jwt-refresco-de-prueba',
  'usuarioId': 'usr-0001',
  'email': 'juan.perez@dominio.com',
  'nombreCompleto': 'Juan Pérez González',
  'perfil': 'PACIENTE',
};

http.Response respuestaJson(int status, Map<String, Object?> cuerpo) =>
    http.Response(
      jsonEncode(cuerpo),
      status,
      headers: {'content-type': 'application/json'},
    );

http.Response detalleDe(int status, String titulo, String detalle) =>
    respuestaJson(status, {
      'type': 'about:blank',
      'title': titulo,
      'detail': detalle,
      'status': status,
    });

SesionRepoHttp repoCon(http.Client clienteHttp, {bool clienteMovil = false}) =>
    SesionRepoHttp(
      clienteMovil: clienteMovil,
      api: ApiClient(
        // Token VACÍO a propósito: POST /api/auth/login es PÚBLICA, el repo
        // no debe exigir ni emitir token (§6.3).
        tokenProvider: const TokenProviderFijo(''),
        baseUrl: _urlBase,
        cliente: clienteHttp,
      ),
    );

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
  group('SesionRepoHttp · petición (ruta pública §6.3)', () {
    test(
      'POST /api/auth/login con body EXACTO de LoginRequest; sin Authorization',
      () async {
        late http.Request capturada;
        final repo = repoCon(
          MockClient((p) async {
            capturada = p;
            return respuestaJson(200, _sesionValida);
          }),
        );

        await repo.iniciarSesion(
          correo: 'juan.perez@dominio.com',
          clave: 'clave-123-ABC',
        );

        expect(capturada.method, 'POST');
        expect(capturada.url.toString(), '$_urlBase/api/auth/login');
        // Keys EXACTAS de LoginRequest (§8.1) — de decodificado y raw.
        expect(
          capturada.body,
          '{"email":"juan.perez@dominio.com","password":"clave-123-ABC"}',
        );
        expect(jsonDecode(capturada.body), {
          'email': 'juan.perez@dominio.com',
          'password': 'clave-123-ABC',
        });
        // Ruta PÚBLICA: SIN token, SIN Authorization, SIN X-Canal (web).
        expect(capturada.headers.containsKey('Authorization'), isFalse);
        expect(capturada.headers.containsKey('X-Canal'), isFalse);
        expect(capturada.headers['Accept'], 'application/json');
        expect(
          capturada.headers['Content-Type']!.split(';').first,
          'application/json',
        );
      },
    );

    test('desde la app móvil manda X-Canal: MOVIL', () async {
      late http.Request capturada;
      final repo = repoCon(
        MockClient((p) async {
          capturada = p;
          return respuestaJson(200, _sesionValida);
        }),
        clienteMovil: true,
      );

      await repo.iniciarSesion(
        correo: 'juan.perez@dominio.com',
        clave: 'clave-123-ABC',
      );

      expect(capturada.headers['X-Canal'], 'MOVIL');
      expect(capturada.headers.containsKey('Authorization'), isFalse);
    });
  });

  test('cerrarSesion usa POST autenticado /api/auth/logout', () async {
    late http.Request capturada;
    final cliente = MockClient((request) async {
      capturada = request;
      return http.Response('', 204);
    });
    final repo = SesionRepoHttp(
      api: ApiClient(
        tokenProvider: const TokenProviderFijo('token-de-sesion'),
        baseUrl: _urlBase,
        cliente: cliente,
      ),
    );

    await repo.cerrarSesion();

    expect(capturada.method, 'POST');
    expect(capturada.url.toString(), '$_urlBase/api/auth/logout');
    expect(capturada.headers['Authorization'], contains('token-de-sesion'));
  });

  group('SesionRepoHttp · respuesta exitosa', () {
    test('200 SesionDTO → Sesion correcta (tokens, usuarioId, email, nombre, perfil)', () async {
      final repo = repoCon(
        MockClient((p) async => respuestaJson(200, _sesionValida)),
      );

      final sesion = await repo.iniciarSesion(
        correo: 'juan.perez@dominio.com',
        clave: 'clave-123-ABC',
      );

      expect(sesion.tokenAcceso, 'jwt-acceso-de-prueba');
      expect(sesion.tokenRefresco, 'jwt-refresco-de-prueba');
      expect(sesion.usuarioId, 'usr-0001');
      expect(sesion.correo, 'juan.perez@dominio.com');
      expect(sesion.nombreCompleto, 'Juan Pérez González');
      expect(sesion.perfil, Perfil.PACIENTE);
    });
  });

  group('SesionRepoHttp · flujos alternativos del backend (§8.3)', () {
    test('401 ProblemDetail → ErrorSesion con el detail español', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            401,
            'Credenciales invalidas',
            'El correo o la contraseña son incorrectos.',
          ),
        ),
      );

      final error = await falloEsperado(
        () => repo.iniciarSesion(correo: 'alguien@dominio.com', clave: 'mala'),
        ErrorSesion,
      );
      expect(
        error.mensajeDeBackend,
        'El correo o la contraseña son incorrectos.',
      );
      expect(error.status, 401);
    });

    test('403 (cuenta sin activar) → ErrorSesion con el detail', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            403,
            'CuentaSinActivar',
            'La cuenta todavía no fue activada. Actívela desde el enlace enviado a su correo.',
          ),
        ),
      );

      final error = await falloEsperado(
        () => repo.iniciarSesion(correo: 'alguien@dominio.com', clave: 'clave'),
        ErrorSesion,
      );
      expect(
        error.mensajeDeBackend,
        'La cuenta todavía no fue activada. Actívela desde el enlace enviado a su correo.',
      );
      expect(error.status, 403);
    });

    test('502 (falla externa) → ErrorServidor con el detail', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            502,
            'Error en servicio externo',
            'No es posible iniciar sesión en este momento.',
          ),
        ),
      );

      final error = await falloEsperado(
        () => repo.iniciarSesion(correo: 'alguien@dominio.com', clave: 'clave'),
        ErrorServidor,
      );
      expect(
        error.mensajeDeBackend,
        'No es posible iniciar sesión en este momento.',
      );
      expect(error.status, 502);
    });

    test('200 malformado (sin accessToken) → ErrorServidor con el mensaje congelado', () async {
      final repo = repoCon(
        MockClient(
          (p) async => respuestaJson(200, {
            'refreshToken': null,
            'usuarioId': 'usr-0001',
            'email': 'juan.perez@dominio.com',
            'nombreCompleto': 'Juan Pérez González',
            'perfil': 'PACIENTE',
          }),
        ),
      );

      final error = await falloEsperado(
        () => repo.iniciarSesion(
          correo: 'juan.perez@dominio.com',
          clave: 'clave',
        ),
        ErrorServidor,
      );
      expect(
        error.mensajeDeBackend,
        'La respuesta del servidor no es una sesión válida.',
      );
    });

    test(
      '200 con perfil desconocido → ErrorServidor con el mensaje congelado',
      () async {
        final repo = repoCon(
          MockClient(
            (p) async =>
                respuestaJson(200, {..._sesionValida, 'perfil': 'JEFE'}),
          ),
        );

        final error = await falloEsperado(
          () => repo.iniciarSesion(
            correo: 'juan.perez@dominio.com',
            clave: 'clave',
          ),
          ErrorServidor,
        );
        expect(
          error.mensajeDeBackend,
          'La respuesta del servidor no es una sesión válida.',
        );
      },
    );
  });

  group('SesionRepoHttp · verificación en dos pasos', () {
    test(
      '202 requiereCodigo → CodigoVerificacionRequerido con el correo',
      () async {
        late http.Request capturada;
        final repo = repoCon(
          MockClient((p) async {
            capturada = p;
            return respuestaJson(202, {
              'requiereCodigo': true,
              'correo': 'j***@dominio.com',
            });
          }),
        );

        await expectLater(
          repo.iniciarSesion(correo: 'juan@dominio.com', clave: 'clave'),
          throwsA(
            isA<CodigoVerificacionRequerido>().having(
              (e) => e.correo,
              'correo',
              'j***@dominio.com',
            ),
          ),
        );
        expect(jsonDecode(capturada.body), {
          'email': 'juan@dominio.com',
          'password': 'clave',
        });
      },
    );

    test('con código lo manda en el cuerpo y devuelve la sesión', () async {
      late http.Request capturada;
      final repo = repoCon(
        MockClient((p) async {
          capturada = p;
          return respuestaJson(200, _sesionValida);
        }),
      );

      final sesion = await repo.iniciarSesion(
        correo: 'juan@dominio.com',
        clave: 'clave',
        codigo: '123456',
      );

      expect(sesion.tokenAcceso, 'jwt-acceso-de-prueba');
      expect((jsonDecode(capturada.body) as Map)['codigo'], '123456');
    });

    test('código incorrecto (400) sube como ApiError con el detail', () async {
      final repo = repoCon(
        MockClient(
          (p) async => detalleDe(
            400,
            'Código inválido',
            'El código es incorrecto. Le quedan 4 intentos.',
          ),
        ),
      );

      final error = await falloEsperado(
        () => repo.iniciarSesion(
          correo: 'juan@dominio.com',
          clave: 'clave',
          codigo: '000000',
        ),
        ErrorDatosInvalidos,
      );
      expect(
        error.mensajeDeBackend,
        'El código es incorrecto. Le quedan 4 intentos.',
      );
    });
  });
}
