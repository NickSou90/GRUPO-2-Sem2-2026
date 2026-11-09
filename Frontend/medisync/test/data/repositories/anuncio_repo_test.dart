import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/anuncio_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/api_error.dart';
import 'package:medisync/data/services/sesion_actual.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/anuncio.dart';
import 'package:medisync/domain/models/sesion.dart';

void main() {
  const respuestaAnuncio = {
    'id': 42,
    'titulo': 'Campaña institucional',
    'texto': null,
    'urlsImagenes': [
      'https://storage.example/anuncios/42/0.png',
      'https://storage.example/anuncios/42/1.jpg',
    ],
    'fechaPublicacion': '2026-11-02T18:30:00',
    'autorNombre': 'Ana Funcionario',
  };

  test(
    'publica texto e imágenes en multipart usando el token de sesión',
    () async {
      final sesion = SesionActual()
        ..guardar(
          const Sesion(
            tokenAcceso: 'jwt-de-sesion',
            tokenRefresco: null,
            usuarioId: '17',
            correo: 'funcionario@example.com',
            nombreCompleto: 'Ana Funcionario',
            perfil: Perfil.FUNCIONARIO,
          ),
        );
      addTearDown(sesion.dispose);
      late http.Request solicitud;
      final api = ApiClient(
        tokenProvider: TokenProviderSesion(sesion),
        baseUrl: 'http://backend.local',
        cliente: MockClient((request) async {
          solicitud = request;
          return http.Response(
            jsonEncode(respuestaAnuncio),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final repositorio = AnuncioRepositoryHttp(api);

      final anuncio = await repositorio.publicar(
        titulo: 'Campaña institucional',
        texto: null,
        imagenes: [
          (nombreArchivo: 'campania.png', bytes: Uint8List.fromList([1, 2, 3])),
          (nombreArchivo: 'afiche.jpg', bytes: Uint8List.fromList([4, 5, 6])),
        ],
      );

      expect(solicitud.method, 'POST');
      expect(solicitud.url.path, '/api/anuncios');
      expect(solicitud.headers['Authorization'], 'Bearer jwt-de-sesion');
      expect(
        solicitud.headers['content-type'],
        startsWith('multipart/form-data;'),
      );
      expect(solicitud.body, contains('name="titulo"'));
      expect(solicitud.body, contains('Campaña institucional'));
      expect(
        RegExp('name="imagenes"; filename=').allMatches(solicitud.body),
        hasLength(2),
      );
      expect(solicitud.body, contains('campania.png'));
      expect(solicitud.body, contains('afiche.jpg'));
      expect(anuncio.id, 42);
      expect(anuncio.texto, isEmpty);
      expect(anuncio.urlsImagenes, hasLength(2));
    },
  );

  test('lista anuncios con paginación y decodifica sus imágenes', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const _TokenPrueba(),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'contenido': [respuestaAnuncio],
            'pagina': 0,
            'tamano': 100,
            'totalElementos': 1,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final anuncios = await AnuncioRepositoryHttp(api).listar();

    expect(solicitud.url.path, '/api/anuncios');
    expect(solicitud.url.queryParameters, {'pagina': '0', 'tamano': '100'});
    expect(solicitud.headers.containsKey('Authorization'), isFalse);
    expect(anuncios.single.urlsImagenes, respuestaAnuncio['urlsImagenes']);
    expect(anuncios.single.autorNombre, 'Ana Funcionario');
  });

  group('RF-19 editar y eliminar', () {
    test('sin medios en la respuesta los arma desde las URLs, sin ruta', () {
      final anuncio = Anuncio.fromJson(respuestaAnuncio);

      expect(anuncio.medios.map((medio) => medio.url), anuncio.urlsImagenes);
      expect(anuncio.medios.every((medio) => medio.ruta == null), isTrue);
    });

    test('editar manda PUT multipart con rutas separadas por coma', () async {
      late http.Request solicitud;
      final repositorio = AnuncioRepositoryHttp(
        ApiClient(
          tokenProvider: const _TokenPrueba(),
          baseUrl: 'http://backend.local',
          cliente: MockClient((request) async {
            solicitud = request;
            return http.Response(
              jsonEncode({
                ...respuestaAnuncio,
                'medios': [
                  {
                    'ruta': '42/2.mp4',
                    'url': 'https://storage.example/anuncios/42/2.mp4',
                    'tipo': 'VIDEO',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final anuncio = await repositorio.editar(
        id: 42,
        titulo: 'Campaña',
        texto: '  Nuevo texto ',
        rutasAEliminar: const ['42/0.png', '42/1.jpg'],
        imagenesNuevas: [
          (nombreArchivo: 'nueva.png', bytes: Uint8List.fromList([7])),
        ],
      );

      expect(solicitud.method, 'PUT');
      expect(solicitud.url.path, '/api/anuncios/42');
      expect(solicitud.headers['Authorization'], 'Bearer jwt-de-prueba');
      expect(solicitud.body, contains('name="rutasAEliminar"'));
      expect(solicitud.body, contains('42/0.png,42/1.jpg'));
      expect(solicitud.body, contains('Nuevo texto'));
      expect(solicitud.body, contains('name="archivos"; filename="nueva.png"'));
      expect(anuncio.medios.single.ruta, '42/2.mp4');
      expect(anuncio.medios.single.esVideo, isTrue);
    });

    test('editar sin rutas ni archivos no manda esos campos', () async {
      late http.Request solicitud;
      final repositorio = AnuncioRepositoryHttp(
        ApiClient(
          tokenProvider: const _TokenPrueba(),
          baseUrl: 'http://backend.local',
          cliente: MockClient((request) async {
            solicitud = request;
            return http.Response(jsonEncode(respuestaAnuncio), 200);
          }),
        ),
      );

      await repositorio.editar(
        id: 42,
        titulo: 'Campaña',
        texto: null,
        rutasAEliminar: const [],
        imagenesNuevas: const [],
      );

      expect(solicitud.body, isNot(contains('rutasAEliminar')));
      expect(solicitud.body, isNot(contains('name="texto"')));
      expect(solicitud.body, isNot(contains('name="archivos"')));
    });

    test('eliminar manda DELETE y avisa si el anuncio no existe', () async {
      final solicitudes = <http.Request>[];
      var estado = 204;
      final repositorio = AnuncioRepositoryHttp(
        ApiClient(
          tokenProvider: const _TokenPrueba(),
          baseUrl: 'http://backend.local',
          cliente: MockClient((request) async {
            solicitudes.add(request);
            return estado == 204
                ? http.Response('', 204)
                : http.Response(
                    jsonEncode({'detail': 'No existe el anuncio 42.'}),
                    estado,
                    headers: {'content-type': 'application/json'},
                  );
          }),
        ),
      );

      await repositorio.eliminar(42);
      expect(solicitudes.single.method, 'DELETE');
      expect(solicitudes.single.url.path, '/api/anuncios/42');

      estado = 404;
      await expectLater(
        repositorio.eliminar(42),
        throwsA(
          isA<ErrorNoEncontrado>().having(
            (error) => error.mensajeDeBackend,
            'mensaje',
            'No existe el anuncio 42.',
          ),
        ),
      );
    });
  });
}

class _TokenPrueba implements TokenProvider {
  const _TokenPrueba();

  @override
  Future<String?> obtenerToken() async => 'jwt-de-prueba';
}
