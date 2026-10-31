import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medisync/data/repositories/usuario_repo.dart';
import 'package:medisync/data/services/api_client.dart';
import 'package:medisync/data/services/token_provider.dart';
import 'package:medisync/domain/models/catalogos.dart';

void main() {
  test('darAlta médico envía POST /api/usuarios/internos con especialidadId', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'id': 7,
            'cedula': '34567890',
            'nombre': 'Martín',
            'apellido': 'Pérez',
            'email': 'mperez@medisync.uy',
            'perfil': 'MEDICO',
            'especialidadId': 3,
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final usuario = await UsuarioRepositoryHttp(api).darAlta(
      perfil: Perfil.medico,
      cedula: '34567890',
      nombre: 'Martín',
      apellido: 'Pérez',
      email: 'mperez@medisync.uy',
      especialidadId: 3,
    );

    expect(solicitud.method, 'POST');
    expect(solicitud.url.path, '/api/usuarios/internos');
    expect(jsonDecode(solicitud.body), {
      'perfil': 'MEDICO',
      'cedula': '34567890',
      'nombre': 'Martín',
      'apellido': 'Pérez',
      'email': 'mperez@medisync.uy',
      'especialidadId': 3,
    });
    expect(usuario.id, 7);
    expect(usuario.perfil, Perfil.medico);
    expect(usuario.especialidadId, 3);
  });

  test('darAlta funcionario no incluye especialidadId', () async {
    late http.Request solicitud;
    final api = ApiClient(
      tokenProvider: const TokenProviderFijo('jwt-de-prueba'),
      baseUrl: 'http://backend.local',
      cliente: MockClient((request) async {
        solicitud = request;
        return http.Response(
          jsonEncode({
            'id': 8,
            'cedula': '12345678',
            'nombre': 'Laura',
            'apellido': 'Gómez',
            'email': 'lgomez@medisync.uy',
            'perfil': 'FUNCIONARIO',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final usuario = await UsuarioRepositoryHttp(api).darAlta(
      perfil: Perfil.funcionario,
      cedula: '12345678',
      nombre: 'Laura',
      apellido: 'Gómez',
      email: 'lgomez@medisync.uy',
    );

    expect(solicitud.method, 'POST');
    expect(solicitud.url.path, '/api/usuarios/internos');
    final body = jsonDecode(solicitud.body) as Map<String, dynamic>;
    expect(body['perfil'], 'FUNCIONARIO');
    expect(body.containsKey('especialidadId'), isFalse);
    expect(usuario.perfil, Perfil.funcionario);
  });
}

