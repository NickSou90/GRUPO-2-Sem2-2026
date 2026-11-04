import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/usuario_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/catalogos.dart';

void main() {
  test('lista todas las páginas y decodifica los datos del usuario', () async {
    final paginasSolicitadas = <String?>[];
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        paginasSolicitadas.add(request.url.queryParameters['page']);
        expect(request.url.path, '/api/usuarios');
        expect(request.headers['Authorization'], 'Bearer jwt-de-prueba');
        final pagina = int.parse(request.url.queryParameters['page']!);
        final contenido = pagina == 0
            ? [
                {
                  'id': 42,
                  'cedula': '12345678',
                  'nombre': 'Ada',
                  'apellido': 'Lovelace',
                  'email': 'ada@example.test',
                  'genero': 'FEMENINO',
                  'perfil': 'MEDICO',
                  'estado': 'ACTIVA',
                  'especialidadId': 7,
                },
              ]
            : [
                {
                  'id': 43,
                  'cedula': '87654321',
                  'nombre': 'Alan',
                  'apellido': 'Turing',
                  'email': 'alan@example.test',
                  'genero': null,
                  'perfil': 'PACIENTE',
                  'estado': 'PENDIENTE_ACTIVACION',
                  'especialidadId': null,
                },
              ];
        return http.Response(
          jsonEncode({
            'contenido': contenido,
            'pagina': pagina,
            'tamano': 100,
            'totalElementos': 2,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final usuarios = await UsuarioRepositoryHttp(api).listar();

    expect(paginasSolicitadas, ['0', '1']);
    expect(usuarios.map((usuario) => usuario.id), [42, 43]);
    expect(usuarios.first.perfil, Perfil.medico);
    expect(usuarios.first.genero, 'FEMENINO');
    expect(usuarios.first.especialidadId, 7);
    expect(usuarios.last.genero, isNull);
  });

  test(
    'da de baja mediante DELETE autenticado al endpoint del usuario',
    () async {
      late http.Request solicitud;
      final api = ApiClient(
        tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
        baseUrl: 'http://backend.local',
        cliente: MockClient((request) async {
          solicitud = request;
          return http.Response('', 204);
        }),
      );

      await UsuarioRepositoryHttp(api).darDeBaja(42);

      expect(solicitud.method, 'DELETE');
      expect(solicitud.url.path, '/api/usuarios/42');
      expect(solicitud.headers['Authorization'], 'Bearer jwt-de-prueba');
    },
  );
}
